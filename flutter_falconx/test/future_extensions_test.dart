import 'dart:io';

import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _dio({int? status, Object? error}) {
  final request = RequestOptions(path: '/x');
  return DioException(
    requestOptions: request,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: request, statusCode: status),
    type: DioExceptionType.badResponse,
    error: error,
  );
}

void main() {
  group('toEitherException', () {
    test('a Dio 404 yields NetworkNotFoundException', () async {
      final result = await Future<int>.error(_dio(status: 404))
          .toEitherException();

      expect(result.getLeft().toNullable(), isA<NetworkNotFoundException>());
    });

    test('a DioException wrapping a CommonException yields it', () async {
      const inner = NoInternetConnectException();
      final result = await Future<int>.error(_dio(error: inner))
          .toEitherException();

      expect(result.getLeft().toNullable(), same(inner));
    });

    test('a connection-level DioException keeps its transport class', () async {
      final result = await Future<int>.error(
        _dio(error: const SocketException('x')),
      ).toEitherException();

      expect(result.getLeft().toNullable()?.type, ConnectivityErrorType.socket);
    });

    test('a non-Dio error converts', () async {
      final result = await Future<int>.error(StateError('x'))
          .toEitherException();

      expect(result.getLeft().toNullable(), isA<CommonException>());
    });

    test('handleError receives the converted exception', () async {
      Object? seen;
      await Future<int>.error(_dio(status: 404)).toEitherException(
        handleError: (error, stackTrace) {
          seen = error;
          return error! as CommonException;
        },
      );

      expect(seen, isA<NetworkNotFoundException>());
    });
  });

  group('toEitherFailure', () {
    test('a Dio 404 without handleError yields a status Failure', () async {
      final result = await Future<int>.error(_dio(status: 404))
          .toEitherFailure();

      expect(
        result.getLeft().toNullable()?.message,
        'The requested resource was not found.',
      );
    });

    test('a non-Dio error converts to a Failure', () async {
      final result = await Future<int>.error(StateError('x')).toEitherFailure();

      expect(result.isLeft(), isTrue);
    });

    test('a Dio 404 converts by status', () async {
      Object? seen;
      final result = await Future<int>.error(_dio(status: 404)).toEitherFailure(
        handleError: (error, stackTrace) {
          seen = error;
          return const Failure(message: 'handled');
        },
      );

      expect(seen, isA<NetworkNotFoundException>());
      expect(result.isLeft(), isTrue);
    });

    test('a DioException wrapping a CommonException keeps it', () async {
      const inner = NoInternetConnectException();
      Object? seen;
      await Future<int>.error(_dio(error: inner)).toEitherFailure(
        handleError: (error, stackTrace) {
          seen = error;
          return const Failure(message: 'handled');
        },
      );

      expect(seen, same(inner));
    });
  });
}
