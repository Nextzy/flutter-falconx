import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NullableContentState', () {
    test('data setter with null clears', () {
      final content = NullableContentState<int>.initial(data: 5)..data = null;
      expect(content.data, isNull);
      expect(content.isSuccess, isTrue);
    });

    test('success(clearData: true) clears', () {
      final content = NullableContentState<int>.initial(data: 5)
        ..success(clearData: true);
      expect(content.data, isNull);
    });

    test('initial(clearData: true) clears', () {
      final content = NullableContentState<int>.initial(data: 5)
        ..initial(clearData: true);
      expect(content.data, isNull);
    });

    test('data: null keeps the data', () {
      final content = NullableContentState<int>.initial(data: 5)
        ..success(data: null);
      expect(content.data, 5);
    });

    test('omitted data is kept', () {
      final content = NullableContentState<int>.initial(data: 5)..loading();
      expect(content.data, 5);
      expect(content.isLoading, isTrue);
    });

    test('a value replaces data', () {
      final content = NullableContentState<List<int>>.initial(data: [1])
        ..success(data: []);
      expect(content.data, isEmpty);
    });

    test('data together with clearData is a programming error', () {
      final content = NullableContentState<int>.initial(data: 5);
      expect(
        () => content.success(data: 1, clearData: true),
        throwsAssertionError,
      );
    });
  });

  group('ContentState', () {
    test('omitted data is kept', () {
      final content = ContentState<int>.initial(1)..loading();
      expect(content.data, 1);
      expect(content.isLoading, isTrue);
    });

    test('explicit null keeps non-nullable data', () {
      final content = ContentState<int>.initial(1)..success(data: null);
      expect(content.data, 1);
    });

    test('a value replaces data', () {
      final content = ContentState<int>.initial(1)..success(data: 2);
      expect(content.data, 2);
    });

    test('initial() keeps and initial(2) replaces', () {
      final content = ContentState<int>.initial(1)..initial();
      expect(content.data, 1);
      content.initial(2);
      expect(content.data, 2);
    });
  });
}
