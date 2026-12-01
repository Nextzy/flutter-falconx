import 'package:flutter_falmodel/flutter_falmodel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('listenState', () {
    test('delivers a success state to onData', () async {
      final received = <WidgetDataState<int?>>[];
      final stream = Stream.value(WidgetDataState<int?>.success(1));

      final subscription = stream.listenState(onData: received.add);
      addTearDown(subscription.cancel);
      await subscription.asFuture<void>();

      expect(received.single.data, 1);
    });

    test('reports the feedback of a fail state through onError', () async {
      Object? reported;
      StackTrace? reportedTrace;
      final stream = Stream.value(
        WidgetDataState<int?>.fail(
          null,
          feedback: const Failure(message: 'timeout'),
        ),
      );

      final subscription = stream.listenState(
        onData: (_) {},
        onError: (error, stackTrace) {
          reported = error;
          reportedTrace = stackTrace;
        },
      );
      addTearDown(subscription.cancel);
      await subscription.asFuture<void>();

      expect(reported, isA<Failure>());
      expect((reported! as Failure).message, 'timeout');
      expect(reportedTrace, isNotNull);
    });
  });
}
