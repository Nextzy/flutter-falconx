import 'dart:io';
import 'dart:typed_data';

/// Size in bytes of the regular file at [path]; null when [path] is empty,
/// missing, or not a regular file (a directory, a pipe, a device).
///
/// One `stat` call, so a device such as `/dev/zero` is rejected before any
/// read can run without end.
Future<int?> regularFileSize(String path) async {
  if (path.isEmpty) return null;
  final stat = await FileStat.stat(path);
  return stat.type == FileSystemEntityType.file ? stat.size : null;
}

Future<Uint8List> readFileBytes(String path) => File(path).readAsBytes();

/// Reads at most [count] leading bytes of the file at [path].
Future<Uint8List> readFileHeader(String path, int count) async {
  final file = await File(path).open();
  try {
    return await file.read(count);
  } finally {
    await file.close();
  }
}
