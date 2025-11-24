/// Simple wrapper representing success/failure outcomes from application-layer
/// use cases.
class UseCaseResult<T> {
  UseCaseResult._(this.data, this.error);

  /// Returns a successful result containing [data].
  factory UseCaseResult.success(T data) => UseCaseResult._(data, null);

  /// Returns a failed result with an explanatory [error] message.
  factory UseCaseResult.failure(String error) => UseCaseResult._(null, error);

  final T? data;
  final String? error;

  bool get isSuccess => error == null;

  /// Convenience accessor for typed data with a more descriptive name.
  T? get value => data;
}
