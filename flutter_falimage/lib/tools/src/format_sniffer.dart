import 'package:flutter_image_compress/flutter_image_compress.dart';

const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
const _jpegSignature = [0xFF, 0xD8, 0xFF];

/// Brands that name an HEVC-coded HEIF file.
const _heicBrands = {
  'heic',
  'heix',
  'hevc',
  'hevx',
  'heim',
  'heis',
  'hevm',
  'hevs',
};

/// Generic HEIF brands: an AVIF can carry them too, so they count as HEIC
/// only next to one of the [_heicBrands].
const _genericHeifBrands = {'mif1', 'msf1'};

const _brandLength = 4;
const _majorBrandOffset = 8;
const _firstCompatibleBrandOffset = 16;

/// Detects a [CompressFormat] from the leading bytes of an image.
///
/// Reads at most 32 bytes: the signature, or the `ftyp` box with its
/// compatible brands. Returns `null` for an unknown format.
///
/// `package:image`'s `findFormatForData` is not used: it validates a whole
/// JPEG, so it rejects a header-only read, and it has no HEIC member.
CompressFormat? sniffCompressFormat(List<int> header) {
  if (_startsWith(header, _pngSignature)) return CompressFormat.png;
  if (_startsWith(header, _jpegSignature)) return CompressFormat.jpeg;
  if (_ascii(header, 0) == 'RIFF' && _ascii(header, 8) == 'WEBP') {
    return CompressFormat.webp;
  }
  if (_ascii(header, 4) == 'ftyp' && _isHeic(header)) {
    return CompressFormat.heic;
  }
  return null;
}

bool _isHeic(List<int> header) {
  final major = _ascii(header, _majorBrandOffset);
  if (_heicBrands.contains(major)) return true;
  if (!_genericHeifBrands.contains(major)) return false;
  final end = _boxEnd(header);
  for (
    var offset = _firstCompatibleBrandOffset;
    offset + _brandLength <= end;
    offset += _brandLength
  ) {
    if (_heicBrands.contains(_ascii(header, offset))) return true;
  }
  return false;
}

/// End of the `ftyp` box, cut to the bytes read.
int _boxEnd(List<int> header) {
  final size =
      header[0] * 0x1000000 +
      header[1] * 0x10000 +
      header[2] * 0x100 +
      header[3];
  return size < header.length ? size : header.length;
}

bool _startsWith(List<int> data, List<int> prefix) {
  if (data.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (data[i] != prefix[i]) return false;
  }
  return true;
}

String? _ascii(List<int> data, int offset) => data.length < offset + 4
    ? null
    : String.fromCharCodes(data.sublist(offset, offset + 4));
