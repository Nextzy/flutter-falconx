import 'package:flutter_falconx/src/src.dart';

extension FalconFutureExtensions<T> on Future<T> {
  Future<Either<Failure, T>> toEitherFailure({
    Failure Function(Object? error, StackTrace stackTrace)? handleError,
  }) => then<Either<Failure, T>>(Right.new).onError((exception, stackTrace) {
    final converted = _toCommonException(exception, stackTrace);
    return Left(
      handleError?.call(converted, stackTrace) ?? converted.toFailure(),
    );
  });

  Future<Either<CommonException, T>> toEitherException({
    CommonException Function(Object? error, StackTrace stackTrace)? handleError,
  }) =>
      then<Either<CommonException, T>>(Right.new)
          .onError((exception, stackTrace) {
            final converted = _toCommonException(exception, stackTrace);
            return Left(handleError?.call(converted, stackTrace) ?? converted);
          });
}

/// Resolves [error] to a [CommonException], keeping what a [DioException]
/// already knows.
///
/// A carried [CommonException] wins. A [DioException] without a response wraps
/// the transport error, which classifies connectivity. Otherwise the HTTP
/// status picks the exception.
CommonException _toCommonException(Object? error, StackTrace stackTrace) {
  if (error is DioException) {
    final inner = error.error;
    if (inner is CommonException) return inner;
    if (error.response == null && inner != null) {
      return inner.toException(stackTrace: stackTrace);
    }
  }
  return error.toException(stackTrace: stackTrace);
}
