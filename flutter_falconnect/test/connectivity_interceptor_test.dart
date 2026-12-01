import 'package:flutter_falconnect/src/src.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity implements Connectivity {
  new(this.result);

  final List<ConnectivityResult> result;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingHandler extends RequestInterceptorHandler {
  bool wasRejected = false;
  Object? rejectedError;

  @override
  void next(RequestOptions requestOptions) {}

  @override
  void reject(
    DioException error, [
    bool callFollowingErrorInterceptor = false,
  ]) {
    wasRejected = true;
    rejectedError = error.error;
  }
}

Future<_RecordingHandler> _intercept(List<ConnectivityResult> result) async {
  final handler = _RecordingHandler();
  await ConnectivityInterceptor(connectivity: _FakeConnectivity(result))
      .onRequest(RequestOptions(path: '/'), handler);
  return handler;
}

void main() {
  group('ConnectivityInterceptor', () {
    final offline = <String, List<ConnectivityResult>>{
      'empty': [],
      'none': [ConnectivityResult.none],
    };
    final online = <String, List<ConnectivityResult>>{
      'other': [ConnectivityResult.other],
      'bluetooth': [ConnectivityResult.bluetooth],
      'satellite': [ConnectivityResult.satellite],
      'wifi and none': [ConnectivityResult.wifi, ConnectivityResult.none],
    };

    for (final entry in offline.entries) {
      test('rejects with NoInternetConnectException on ${entry.key}', () async {
        final handler = await _intercept(entry.value);

        expect(handler.wasRejected, isTrue);
        expect(handler.rejectedError, isA<NoInternetConnectException>());
      });
    }

    for (final entry in online.entries) {
      test('passes the request on ${entry.key}', () async {
        final handler = await _intercept(entry.value);

        expect(handler.wasRejected, isFalse);
      });
    }
  });
}
