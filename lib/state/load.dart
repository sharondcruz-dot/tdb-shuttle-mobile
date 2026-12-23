/// The state of data fetched from the API: loading, loaded, or failed.
sealed class Load<T> {
  const Load();
}

final class Loading<T> extends Load<T> {
  const Loading();
}

final class Loaded<T> extends Load<T> {
  const Loaded(this.value);

  final T value;
}

final class LoadFailed<T> extends Load<T> {
  const LoadFailed(this.error);

  final Object error;
}
