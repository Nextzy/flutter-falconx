import 'dart:convert';

/// Formats [message] for printing: maps and iterables as indented JSON,
/// everything else through `toString`.
///
/// Falls back to `toString` when [message] cannot be JSON-encoded.
String formatLogMessage(Object? message) {
  if (message is Map<Object?, Object?> || message is Iterable<Object?>) {
    try {
      return const JsonEncoder.withIndent('  ').convert(message);
    } on Object {
      return message.toString();
    }
  }
  return '$message';
}

/// Joins [message] to its prefix: [tag], else the type of [error], else none.
String logLine(Object? message, {String? tag, Object? error}) {
  final prefix = tag ?? (error == null ? null : '${error.runtimeType}');
  return prefix == null ? '$message' : '$prefix: $message';
}
