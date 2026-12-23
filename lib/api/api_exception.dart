enum ApiErrorCode {
  network,
  notFound,
  invalidRequest,
  tripDeparted,
  tripFull,
  notEnoughSeats,
  idempotencyKeyReused,
}

/// Every failure from the API. [message] is safe to show to the pilgrim.
class ApiException implements Exception {
  const ApiException(this.code, this.message);

  const ApiException.network()
      : code = ApiErrorCode.network,
        message = 'Network problem. Check your connection and try again.';

  final ApiErrorCode code;
  final String message;

  /// Only network failures are worth retrying unchanged.
  bool get isRetryable => code == ApiErrorCode.network;

  @override
  String toString() => 'ApiException(${code.name}): $message';
}
