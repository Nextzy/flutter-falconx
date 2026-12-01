import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

class _PopCall {
  new(this.didPop, this.result);

  final bool didPop;
  final Object? result;
}

class _PageCubit extends Cubit<WidgetDataState<int>> {
  new() : super(WidgetDataState<int>.initial(0));
}

class _Page extends StatefulWidget {
  const new({required this.calls, this.canPop});

  final List<_PopCall> calls;
  final CanPopListener<WidgetDataState<int>>? canPop;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends FalconWidgetBlocState<_Page, _PageCubit, int> {
  @override
  Widget build(BuildContext context) => buildWithBloc(
    canPop: widget.canPop,
    onPop: (state, didPop, result) =>
        widget.calls.add(_PopCall(didPop, result)),
    builder: (context, state) => const Text('page'),
  );
}

Future<void> _pumpHome(WidgetTester tester, _Page page) async {
  await tester.pumpWidget(
    BlocProvider<_PageCubit>(
      create: (_) => _PageCubit(),
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('onPop fires with didPop true when the route pops', (
    tester,
  ) async {
    final calls = <_PopCall>[];
    await _pumpHome(tester, _Page(calls: calls));

    tester.state<NavigatorState>(find.byType(Navigator)).pop('done');
    await tester.pumpAndSettle();

    expect(calls, hasLength(1));
    expect(calls.single.didPop, isTrue);
    expect(calls.single.result, 'done');
    expect(find.text('page'), findsNothing);
  });

  testWidgets('onPop fires with didPop false when canPop blocks the pop', (
    tester,
  ) async {
    final calls = <_PopCall>[];
    await _pumpHome(tester, _Page(calls: calls, canPop: (_) => false));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(calls, hasLength(1));
    expect(calls.single.didPop, isFalse);
    expect(find.text('page'), findsOneWidget);
  });
}
