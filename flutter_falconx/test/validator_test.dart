import 'package:flutter_falconx/flutter_falconx.dart';
import 'package:flutter_test/flutter_test.dart';

class _OptionalValidator extends ValidatorCubit<String> {
  @override
  Failure? onValidate(String? data) => null;
}

void main() {
  group('ValidatorCubit', () {
    test('a server error keeps the data and stays invalid', () {
      final validator = _OptionalValidator()
        ..validate('hello')
        ..emitErrorMessage('taken');

      expect(validator.state.data, 'hello');
      expect(validator.state.failure?.message, 'taken');
      expect(validator.isValid, isFalse);
    });

    test('validate clears a server error', () {
      final validator = _OptionalValidator()
        ..validate('hello')
        ..emitErrorMessage('taken')
        ..validate('hello2');

      expect(validator.isValid, isTrue);
    });
  });

  group('ValidateState.copyWith', () {
    test('clearFailure clears the failure', () {
      const state = ValidateState<String>(failure: Failure(message: 'x'));
      expect(state.copyWith(clearFailure: true).failure, isNull);
    });

    test('failure: null keeps the failure', () {
      const state = ValidateState<String>(failure: Failure(message: 'x'));
      expect(state.copyWith(failure: null).failure?.message, 'x');
    });

    test('clearData clears nullable data', () {
      const state = ValidateState<String>(data: 'a');
      expect(state.copyWith(clearData: true).data, isNull);
    });

    test('data: null keeps the data', () {
      const state = ValidateState<String>(data: 'a');
      expect(state.copyWith(data: null).data, 'a');
    });

    test('a value replaces the current one', () {
      const state = ValidateState<String>(data: 'a');
      expect(state.copyWith(data: 'b').data, 'b');
    });

    test('omitted arguments keep the current values', () {
      const state = ValidateState<String>(
        data: 'a',
        failure: Failure(message: 'x'),
      );
      final copy = state.copyWith(build: true);
      expect(copy.data, 'a');
      expect(copy.failure?.message, 'x');
      expect(copy.canBuild, isTrue);
    });

    test('a value together with its clear flag is a programming error', () {
      const state = ValidateState<String>(data: 'a');
      expect(
        () => state.copyWith(data: 'b', clearData: true),
        throwsAssertionError,
      );
      expect(
        () => state.copyWith(
          failure: const Failure(message: 'x'),
          clearFailure: true,
        ),
        throwsAssertionError,
      );
    });
  });
}
