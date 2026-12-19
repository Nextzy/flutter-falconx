@TestOn('browser')
library;

import 'package:flutter_falimage/flutter_falimage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a path input throws UnsupportedError on web', () {
    expect(
      () => ImageCompressTool.compress(const ImageInput.path('a.jpg')),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('compressAll maps a path input to null on web', () async {
    final out = await ImageCompressTool.compressAll(const [
      ImageInput.path('a.jpg'),
    ]);

    expect(out, [null]);
  });
}
