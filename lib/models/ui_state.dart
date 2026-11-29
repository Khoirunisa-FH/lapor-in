enum UiStatus { loading, data, empty, error }

class UiState<T> {
  final UiStatus status;
  final T? data;
  final String? message;

  const UiState._({required this.status, this.data, this.message});

  const UiState.loading() : this._(status: UiStatus.loading);

  const UiState.data(T value) : this._(status: UiStatus.data, data: value);

  const UiState.empty() : this._(status: UiStatus.empty);

  const UiState.error(String message)
    : this._(status: UiStatus.error, message: message);
}
