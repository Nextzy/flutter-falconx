import 'package:flutter_falconx/src/src.dart';

class ValidateState<DATA> {
  const new({this.data, this.failure, this.canBuild = false});

  final DATA? data;
  final Failure? failure;
  final bool canBuild;

  /// Returns a copy with the given fields replaced.
  ///
  /// A non-null [data] or [failure] replaces the current value, `null` keeps
  /// it, and [clearData] or [clearFailure] sets it to `null`.
  ValidateState<DATA> copyWith({
    DATA? data,
    Failure? failure,
    bool? build,
    bool clearData = false,
    bool clearFailure = false,
  }) {
    assert(!(data != null && clearData), 'Pass data or clearData, not both.');
    assert(
      !(failure != null && clearFailure),
      'Pass failure or clearFailure, not both.',
    );
    return ValidateState(
      data: clearData ? null : data ?? this.data,
      failure: clearFailure ? null : failure ?? this.failure,
      canBuild: build ?? canBuild,
    );
  }

  @override
  String toString() {
    return 'ValidatorState{data: $data, failure: $failure, build: $canBuild}';
  }
}
