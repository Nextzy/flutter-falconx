import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FullWidgetStatesNotifier', () {
    test('disabled keeps the other states and restores them on enable', () {
      final notifier = FullWidgetStatesNotifier()..select = true;
      final before = {...notifier.value.value};

      notifier.disabled = true;
      expect(notifier.hasState(FullWidgetState.disabled), isTrue);
      expect(notifier.hasState(FullWidgetState.selected), isTrue);

      notifier.disabled = false;
      expect(notifier.value.value, before);
    });
  });
}
