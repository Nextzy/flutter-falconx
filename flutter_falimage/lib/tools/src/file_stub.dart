import 'dart:typed_data';

/// Web has no files.
Future<int?> regularFileSize(String path) =>
    throw UnsupportedError('Reading files is not supported on web.');

Future<Uint8List> readFileBytes(String path) =>
    throw UnsupportedError('Reading files is not supported on web.');

Future<Uint8List> readFileHeader(String path, int count) =>
    throw UnsupportedError('Reading files is not supported on web.');
