import 'package:flutter_falconx/src/src.dart';

typedef ValidateWidgetBuilder<DATA> = Widget Function(
  BuildContext context,
  bool valid,
  DATA? data,
  Failure? failure,
);

abstract class ValidatorCubit<DATA> extends Cubit<ValidateState<DATA?>> {
  new() : super(const ValidateState(data: null));

  Failure? onValidate(DATA? data);

  bool get isValid => state.failure == null && onValidate(state.data) == null;

  bool get isInvalid => !isValid;

  Failure? validate(DATA? data, {bool canBuild = false}) {
    final failure = onValidate(data);
    emit(ValidateState(data: data, failure: failure, canBuild: canBuild));
    return failure;
  }

  void clear() {
    emit(const ValidateState(data: null));
  }

  void emitErrorMessage(
    String? userMessage, {
    FeedbackLevel level = FeedbackLevel.medium,
  }) {
    emit(
      ValidateState<DATA?>(
        data: state.data,
        failure: Failure(message: userMessage, level: level),
      ),
    );
  }
}

class ValidateBuilder<B extends Cubit<ValidateState<DATA?>>, DATA>
    extends StatelessWidget {
  const new({super.key, this.source, required this.builder});

  final B? source;
  final ValidateWidgetBuilder<DATA> builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<B, ValidateState<DATA?>>(
      bloc: source,
      buildWhen: (previous, current) {
        if (previous.failure != current.failure) {
          return true;
        } else {
          return current.canBuild;
        }
      },
      builder: (context, state) =>
          builder(context, state.failure == null, state.data, state.failure),
    );
  }
}
