import 'package:flutter_falconnect/src/src.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EitherStreamFetcherList', () {
    test('closes the fetcher that a type-mismatched fetch replaces', () async {
      final list = EitherStreamFetcherList();
      final c1 = StreamController<Either<Failure, int>>();
      final c2 = StreamController<Either<Failure, String>>();
      addTearDown(() async {
        await list.closeAsync();
        await c1.close();
        await c2.close();
      });

      list.fetchStream<int>(key: 'k', call: c1.stream).listen((_) {});
      expect(c1.hasListener, isTrue);

      list.fetchStream<String>(key: 'k', call: c2.stream).listen((_) {});
      await Future<void>.delayed(Duration.zero);

      expect(c1.hasListener, isFalse);
      expect(c2.hasListener, isTrue);
      expect(list.activeCount, 1);
    });
  });
}
