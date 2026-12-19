import 'dart:typed_data';

/// The image `ImageCompressTool.compress` reads.
sealed class ImageInput {
  /// An image already in memory; works on every platform.
  const factory bytes(Uint8List bytes) = BytesImageInput;

  /// An image file on disk; not supported on web.
  const factory path(String path) = PathImageInput;
}

/// An in-memory image.
final class BytesImageInput implements ImageInput {
  const new(this.bytes);

  final Uint8List bytes;
}

/// An image file at [path].
final class PathImageInput implements ImageInput {
  const new(this.path);

  final String path;
}
