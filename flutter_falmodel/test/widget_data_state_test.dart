import 'package:flutter_falmodel/flutter_falmodel.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Transition = WidgetDataState<int?> Function(
  WidgetDataState<int?> state, {
  int? data,
  String? id,
  bool clearData,
  bool clearId,
});

final _transitions = <String, _Transition>{
  'toState': (s, {data, id, clearData = false, clearId = false}) => s.toState(
    FullWidgetState.normal,
    data: data,
    id: id,
    clearData: clearData,
    clearId: clearId,
  ),
  'toInitial': (s, {data, id, clearData = false, clearId = false}) =>
      s.toInitial(data: data, id: id, clearData: clearData, clearId: clearId),
  'toNormal': (s, {data, id, clearData = false, clearId = false}) =>
      s.toNormal(data: data, id: id, clearData: clearData, clearId: clearId),
  'toEmpty': (s, {data, id, clearData = false, clearId = false}) =>
      s.toEmpty(data: data, id: id, clearData: clearData, clearId: clearId),
  'toLoading': (s, {data, id, clearData = false, clearId = false}) =>
      s.toLoading(data: data, id: id, clearData: clearData, clearId: clearId),
  'toSuccess': (s, {data, id, clearData = false, clearId = false}) =>
      s.toSuccess(data: data, id: id, clearData: clearData, clearId: clearId),
  'toWarning': (s, {data, id, clearData = false, clearId = false}) =>
      s.toWarning(data: data, id: id, clearData: clearData, clearId: clearId),
  'toFail': (s, {data, id, clearData = false, clearId = false}) =>
      s.toFail(data: data, id: id, clearData: clearData, clearId: clearId),
  'toHovered': (s, {data, id, clearData = false, clearId = false}) =>
      s.toHovered(data: data, id: id, clearData: clearData, clearId: clearId),
  'toFocused': (s, {data, id, clearData = false, clearId = false}) =>
      s.toFocused(data: data, id: id, clearData: clearData, clearId: clearId),
  'toPressed': (s, {data, id, clearData = false, clearId = false}) =>
      s.toPressed(data: data, id: id, clearData: clearData, clearId: clearId),
  'toDragged': (s, {data, id, clearData = false, clearId = false}) =>
      s.toDragged(data: data, id: id, clearData: clearData, clearId: clearId),
  'toSelected': (s, {data, id, clearData = false, clearId = false}) =>
      s.toSelected(data: data, id: id, clearData: clearData, clearId: clearId),
  'toScrolledUnder': (s, {data, id, clearData = false, clearId = false}) =>
      s.toScrolledUnder(
        data: data,
        id: id,
        clearData: clearData,
        clearId: clearId,
      ),
  'toDisabled': (s, {data, id, clearData = false, clearId = false}) =>
      s.toDisabled(data: data, id: id, clearData: clearData, clearId: clearId),
  'toCancel': (s, {data, id, clearData = false, clearId = false}) =>
      s.toCancel(data: data, id: id, clearData: clearData, clearId: clearId),
};

void main() {
  group('literal inference', () {
    test('toSuccess(data: []) on a list state yields an empty list', () {
      final s = WidgetDataState<List<int>>.success(const [1])
          .toSuccess(data: []);
      expect(s.data, isEmpty);
    });

    test('toSuccess(data: 0) on a double state yields 0.0', () {
      final s = WidgetDataState<double>.success(1.5).toSuccess(data: 0);
      expect(s.data, 0.0);
    });
  });

  group('keep and clear', () {
    test('omitted data keeps current data', () {
      expect(WidgetDataState<int>.success(1).toLoading().data, 1);
    });

    test('data: null keeps nullable data', () {
      final s = WidgetDataState<List<int>?>.success(const [1])
          .toEmpty(data: null);
      expect(s.data, [1]);
    });

    test('data: null keeps non-nullable data', () {
      expect(WidgetDataState<int>.success(1).toSuccess(data: null).data, 1);
    });

    test('clearData clears nullable data', () {
      final s = WidgetDataState<List<int>?>.success(const [1])
          .toEmpty(clearData: true);
      expect(s.data, isNull);
    });

    test('id: null keeps the id and clearId clears it', () {
      final s = WidgetDataState<int>.success(1, id: 'a');
      expect(s.copyWith(id: null).id, 'a');
      expect(s.copyWith(clearId: true).id, isNull);
    });

    test('data together with clearData is a programming error', () {
      expect(
        () =>
            WidgetDataState<int?>.success(1)
                .toSuccess(data: 2, clearData: true),
        throwsAssertionError,
      );
    });

    test('id together with clearId is a programming error', () {
      expect(
        () => WidgetDataState<int>.success(1).toSuccess(id: 'b', clearId: true),
        throwsAssertionError,
      );
    });

    test('clearData on non-nullable T is a programming error', () {
      expect(
        () => WidgetDataState<int>.success(1).toSuccess(clearData: true),
        throwsAssertionError,
      );
    });
  });

  group('every transition', () {
    for (final entry in _transitions.entries) {
      test(entry.key, () {
        final start = WidgetDataState<int?>.success(1, id: 'a');
        final transition = entry.value;

        final kept = transition(start);
        expect(kept.data, 1);
        expect(kept.id, 'a');
        expect(transition(start, data: null, id: null).data, 1);
        expect(transition(start, data: null, id: null).id, 'a');
        expect(transition(start, clearId: true).id, isNull);
        expect(transition(start, clearData: true).data, isNull);
        expect(transition(start, data: 2, id: 'b').data, 2);
        expect(transition(start, data: 2, id: 'b').id, 'b');
      });
    }
  });

  group('copyWith', () {
    test('data: null keeps and clearData clears nullable data', () {
      final s = WidgetDataState<int?>.success(1);
      expect(s.copyWith(data: null).data, 1);
      expect(s.copyWith(clearData: true).data, isNull);
    });

    test('a non-null data replaces', () {
      expect(WidgetDataState<int>.success(1).copyWith(data: 3).data, 3);
    });
  });
}
