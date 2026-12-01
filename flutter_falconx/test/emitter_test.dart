import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Step { loading, keep, clear, clearId, replace, saveInitial }

class _TestBloc extends Bloc<_Step, WidgetDataState<int?>> {
  new() : super(WidgetDataState<int?>.success(1, id: 'a')) {
    on<_Step>((event, emit) {
      switch (event) {
        case _Step.loading:
          emit.loading(state);
        case _Step.keep:
          emit.success(state, data: null, id: null);
        case _Step.clear:
          emit.success(state, clearData: true);
        case _Step.clearId:
          emit.success(state, clearId: true);
        case _Step.replace:
          emit.success(state, data: 2, id: 'b');
        case _Step.saveInitial:
          emit.saveInitial(state);
      }
    });
  }
}

void main() {
  group('WidgetDataStateEmitterExtensions', () {
    Future<WidgetDataState<int?>> emitted(_Step step) async {
      final bloc = _TestBloc()..add(step);
      final next = await bloc.stream.first;
      await bloc.close();
      return next;
    }

    test('omitted data and id are kept', () async {
      final next = await emitted(_Step.loading);
      expect(next.isLoading, isTrue);
      expect(next.id, 'a');
      expect(next.data, 1);
    });

    test('data: null and id: null keep the current values', () async {
      final next = await emitted(_Step.keep);
      expect(next.data, 1);
      expect(next.id, 'a');
    });

    test('clearData clears nullable data and keeps the id', () async {
      final next = await emitted(_Step.clear);
      expect(next.isSuccess, isTrue);
      expect(next.data, isNull);
      expect(next.id, 'a');
    });

    test('clearId clears the id and keeps the data', () async {
      final next = await emitted(_Step.clearId);
      expect(next.id, isNull);
      expect(next.data, 1);
    });

    test('a value replaces data and id', () async {
      final next = await emitted(_Step.replace);
      expect(next.data, 2);
      expect(next.id, 'b');
    });

    test('saveInitial emits build false', () async {
      final next = await emitted(_Step.saveInitial);
      expect(next.isInitial, isTrue);
      expect(next.build, isFalse);
    });
  });
}
