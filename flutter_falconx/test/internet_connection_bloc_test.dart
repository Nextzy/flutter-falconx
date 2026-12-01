import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConnectivity implements Connectivity {
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('InternetConnectionBloc', () {
    test('ignores a result delivered after close', () async {
      final bloc = InternetConnectionBloc(
        initialResult: const [ConnectivityResult.none],
        connectivity: _FakeConnectivity(),
      );
      await bloc.close();

      expect(
        () => bloc.onConnectivityChanged(const [ConnectivityResult.wifi]),
        returnsNormally,
      );
    });

    final cases = <String, ({List<ConnectivityResult> result, bool online})>{
      'wifi': (result: const [ConnectivityResult.wifi], online: true),
      'other': (result: const [ConnectivityResult.other], online: true),
      'none': (result: const [ConnectivityResult.none], online: false),
      'empty': (result: const <ConnectivityResult>[], online: false),
    };
    for (final entry in cases.entries) {
      test('isConnectedInternet is ${entry.value.online} for ${entry.key}', () {
        final bloc = InternetConnectionBloc(
          initialResult: entry.value.result,
          connectivity: _FakeConnectivity(),
        );
        addTearDown(bloc.close);

        expect(bloc.isConnectedInternet, entry.value.online);
        expect(bloc.isNotConnectedInternet, !entry.value.online);
      });
    }
  });
}
