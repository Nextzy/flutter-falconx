import 'package:flutter/foundation.dart';
import 'package:flutter_faltool/flutter_faltool.dart';
import 'package:flutter_faltool/utils/src/log_format.dart';
import 'package:flutter_test/flutter_test.dart';

class _Unencodable {
  @override
  String toString() => 'unencodable';
}

void main() {
  group('formatLogMessage', () {
    test('keeps scalars and null as plain text', () {
      expect(formatLogMessage('a\nb'), 'a\nb');
      expect(formatLogMessage(1.5), '1.5');
      expect(formatLogMessage(true), 'true');
      expect(formatLogMessage(null), 'null');
    });

    test('pretty-prints maps and lists as indented JSON', () {
      expect(formatLogMessage({'a': 1}), '{\n  "a": 1\n}');
      expect(formatLogMessage([1, 2]), '[\n  1,\n  2\n]');
    });

    test('falls back to toString when encoding fails', () {
      expect(formatLogMessage([_Unencodable()]), '[unencodable]');
    });
  });

  group('logLine', () {
    test('adds no prefix without tag and error', () {
      expect(logLine('started'), 'started');
    });

    test('prefers the tag, then the error type', () {
      expect(logLine('x', tag: 'Auth', error: 1), 'Auth: x');
      expect(
        logLine('x', error: const FormatException()),
        'FormatException: x',
      );
    });
  });

  group('Log styled output', () {
    final printed = <String>[];
    late DebugPrintCallback originalDebugPrint;

    setUp(() {
      printed.clear();
      originalDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    });

    tearDown(() => debugPrint = originalDebugPrint);

    test('title prints a multi-line string unquoted', () {
      Log.title('a\nb');
      expect(printed.single, contains('a\nb'));
      expect(printed.single, isNot(contains(r'\n')));
      expect(printed.single, isNot(contains('"')));
    });

    test('title prints null as null, not Null', () {
      Log.title(null);
      expect(printed.single, contains('null'));
      expect(printed.single, isNot(contains('Null')));
    });

    test('success prints a map as indented JSON', () {
      Log.success({'k': 1});
      expect(printed.single, contains('{\n  "k": 1\n}'));
    });
  });
}
