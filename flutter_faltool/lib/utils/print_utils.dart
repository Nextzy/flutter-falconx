import 'package:ansicolor/ansicolor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_faltool/utils/src/log_format.dart';

final AnsiPen _normal = AnsiPen()..white(bold: true);
final AnsiPen _error = AnsiPen()..red(bold: true);
final AnsiPen _success = AnsiPen()..green(bold: true);

/// Prints [message] in white, pretty-printed, in debug mode only.
void printInfo(Object? message) {
  if (kDebugMode) {
    print(_normal(formatLogMessage(message)));
  }
}

/// Prints [message] and an optional [stacktrace] in red, debug mode only.
void printError(Object? message, [StackTrace? stacktrace]) {
  if (kDebugMode) {
    print(_error(formatLogMessage(message)));
    if (stacktrace != null) {
      print(_error(stacktrace.toString().trimRight()));
    }
  }
}

/// Prints [message] in green, pretty-printed, in debug mode only.
void printSuccess(Object? message) {
  if (kDebugMode) {
    print(_success(formatLogMessage(message)));
  }
}
