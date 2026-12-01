sealed class UiState<T> {
  const UiState();
}

class Idle<T> extends UiState<T> {
  const Idle();
}

class Loading<T> extends UiState<T> {
  const Loading({this.previous});
  final T? previous;
}

class Success<T> extends UiState<T> {
  const Success(this.data, {this.fromCache = false, this.savedAt});
  final T data;
  final bool fromCache;
  final DateTime? savedAt;
}

class Failure<T> extends UiState<T> {
  const Failure(this.message, {this.previous});
  final String message;
  final T? previous;
}
