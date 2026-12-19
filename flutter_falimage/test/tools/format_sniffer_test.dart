import 'dart:convert';

import 'package:flutter_falimage/tools/src/format_sniffer.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';

/// An `ftyp` box: size, `ftyp`, [major], a minor version, then [compatible].
List<int> _ftyp(String major, [List<String> compatible = const []]) => [
  0,
  0,
  0,
  16 + 4 * compatible.length,
  ...ascii.encode('ftyp$major'),
  0,
  0,
  0,
  0,
  for (final brand in compatible) ...ascii.encode(brand),
];

void main() {
  test('PNG signature is png', () {
    expect(
      sniffCompressFormat([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]),
      CompressFormat.png,
    );
  });

  test('JPEG signature is jpeg', () {
    expect(
      sniffCompressFormat([0xFF, 0xD8, 0xFF, 0xE0, 0, 16]),
      CompressFormat.jpeg,
    );
  });

  test('RIFF....WEBP is webp', () {
    expect(
      sniffCompressFormat([
        ...ascii.encode('RIFF'),
        1,
        2,
        3,
        4,
        ...ascii.encode('WEBP'),
      ]),
      CompressFormat.webp,
    );
  });

  test('every HEIC major brand is heic', () {
    for (final brand in [
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'hevm',
      'hevs',
    ]) {
      expect(
        sniffCompressFormat(_ftyp(brand)),
        CompressFormat.heic,
        reason: brand,
      );
    }
  });

  test('a generic HEIF brand is heic only with a HEIC compatible brand', () {
    for (final generic in ['mif1', 'msf1']) {
      expect(
        sniffCompressFormat(_ftyp(generic, ['mif1', 'heic'])),
        CompressFormat.heic,
        reason: generic,
      );
      expect(sniffCompressFormat(_ftyp(generic)), isNull, reason: generic);
    }
  });

  test('an AVIF with the mif1 brand is not heic', () {
    expect(sniffCompressFormat(_ftyp('mif1', ['avif', 'miaf'])), isNull);
  });

  test('bytes past the ftyp box are not compatible brands', () {
    expect(
      sniffCompressFormat([..._ftyp('mif1'), ...ascii.encode('heic')]),
      isNull,
    );
  });

  test('an unrelated ftyp brand is null', () {
    expect(sniffCompressFormat(_ftyp('mp42')), isNull);
  });

  test('GIF and empty input are null', () {
    expect(sniffCompressFormat([0x47, 0x49, 0x46, 0x38]), isNull);
    expect(sniffCompressFormat(const []), isNull);
  });
}
