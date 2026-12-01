import 'package:flutter_falconx/src/src.dart';

class NullableContentState<T> extends Cubit<WidgetDataState<T?>> {
  new initial({T? data, UserFeedback? feedback})
    : super(WidgetDataState.initial(data, feedback: feedback));

  bool get isInitial => state.isInitial; //
  bool get isEmpty => state.isEmpty; //
  bool get isSelected => state.isSelected; //
  bool get isDisabled => state.isDisabled; //
  bool get isLoading => state.isLoading; //
  bool get isSuccess => state.isSuccess; //
  bool get isFail => state.isFail; //
  bool get isWarning => state.isWarning; //
  bool get isCancel => state.isCancel; //

  bool get isNotInitial => !isInitial; //
  bool get isNotEmpty => !isEmpty; //
  bool get isNotSelected => !isSelected; //
  bool get isNotDisabled => !isDisabled; //
  bool get isNotLoading => !isLoading; //
  bool get isNotSuccess => !isSuccess; //
  bool get isNotFail => !isFail; //
  bool get isNotWarning => !isWarning; //
  bool get isNotCancel => !isCancel; //

  FullWidgetState get status => state.state;

  T? get data => state.data;

  set data(T? data) => emit(WidgetDataState.success(data));

  /// Returns the data a helper emits: [data] replaces, `null` keeps, and
  /// [clearData] clears.
  T? _resolve(T? data, {required bool clearData}) {
    assert(!(data != null && clearData), 'Pass data or clearData, not both.');
    return clearData ? null : data ?? state.data;
  }

  void initial({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.initial(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void empty() {
    emit(WidgetDataState.empty(null));
  }

  void success({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.success(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void loading({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.loading(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void cancel({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.cancel(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void disabled({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.disabled(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void warning({T? data, bool clearData = false, Warning? feedback}) {
    emit(
      WidgetDataState.warning(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void selected({T? data, bool clearData = false, UserFeedback? feedback}) {
    emit(
      WidgetDataState.selected(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }

  void fail({T? data, bool clearData = false, Failure? feedback}) {
    emit(
      WidgetDataState.fail(
        _resolve(data, clearData: clearData),
        feedback: feedback,
      ),
    );
  }
}

class NullableContentBuilder<T>
    extends BlocBuilder<NullableContentState<T>, WidgetDataState<T?>> {
  const new({
    super.key,
    required NullableContentState<T> content,
    super.buildWhen,
    required super.builder,
  }) : super(bloc: content);
}
