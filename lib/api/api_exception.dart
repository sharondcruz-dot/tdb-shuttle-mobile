enum ApiErrorCode {
  network,
  notFound,
  invalidRequest,
  tripDeparted,
  tripFull,
  notEnoughSeats,
  idempotencyKeyReused,
}

/// Every failure from the API.
///
/// The app shows the pilgrim a message chosen by [code], in their language
/// (`describeError`). [message] is the server's English wording, kept for
/// logs. Codes whose message needs a value carry it: [seatsLeft] for
/// [ApiErrorCode.notEnoughSeats], [bookingId] for
/// [ApiErrorCode.idempotencyKeyReused].
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.seatsLeft, this.bookingId});

  const ApiException.network()
      : code = ApiErrorCode.network,
        message = 'Network problem. Check your connection and try again.',
        seatsLeft = null,
        bookingId = null;

  final ApiErrorCode code;
  final String message;
  final int? seatsLeft;
  final String? bookingId;

  /// Only network failures are worth retrying unchanged.
  bool get isRetryable => code == ApiErrorCode.network;

  @override
  String toString() => 'ApiException(${code.name}): $message';
}
