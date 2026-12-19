import 'package:flutter/foundation.dart';
import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Call { future, stream }

class _ErroringBloc extends Bloc<_Call, WidgetDataState<int?>> {
  new(this.onFailure) : super(WidgetDataState<int?>.initial(null)) {
    on<_Call>((event, emit) async {
      switch (event) {
        case _Call.future:
          await emit.callResultFuture<int>(
            call: Future<Result<int>>.error(StateError('x')),
            onData: emit.call,
            onFailure: onFailure,
          );
        case _Call.stream:
          await emit.callResultStream<int>(
            call: Stream<Result<int>>.error(StateError('x')),
            onData: emit.call,
            onFailure: onFailure,
          );
      }
    });
  }

  final VoidFailureCallback onFailure;
}

class _ResultBloc extends Bloc<_Call, WidgetDataState<int?>> {
  new(this.result, this.onFailure)
    : super(WidgetDataState<int?>.initial(null)) {
    on<_Call>((event, emit) async {
      switch (event) {
        case _Call.future:
          await emit.callResultFuture<int>(
            call: Future.syncValue(result),
            onData: emit.call,
            onFailure: onFailure,
          );
        case _Call.stream:
          await emit.callResultStream<int>(
            call: Stream.value(result),
            onData: emit.call,
            onFailure: onFailure,
          );
      }
    });
  }

  final Result<int> result;
  final VoidFailureCallback onFailure;
}

void main() {
  group('callResult failure delivery', () {
    late List<Failure> failures;
    late List<FlutterErrorDetails> reported;
    late FlutterExceptionHandler? previousHandler;

    setUp(() {
      failures = [];
      reported = [];
      previousHandler = FlutterError.onError;
      FlutterError.onError = reported.add;
    });

    tearDown(() => FlutterError.onError = previousHandler);

    for (final call in _Call.values) {
      test(
        '$call: a failed Result calls onFailure once, reports nothing',
        () async {
          final bloc = _ResultBloc(
            Result<int>.dataFailure(code: 'boom'),
            failures.add,
          )..add(call);
          await pumpEventQueue();
          await bloc.close();

          expect(failures, hasLength(1));
          expect(reported, isEmpty);
        },
      );

      test(
        '$call: a source error calls onFailure once, reports nothing',
        () async {
          final bloc = _ErroringBloc(failures.add)..add(call);
          await pumpEventQueue();
          await bloc.close();

          expect(failures, hasLength(1));
          expect(reported, isEmpty);
        },
      );
    }
  });
}
