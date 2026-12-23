import '../util/idempotency_key.dart';

/// The idempotency key of each booking attempt that has not clearly
/// succeeded yet, by trip.
///
/// Lives as long as the app, not the booking form, so a pilgrim who backs
/// out after an error and opens the same bus again carries on the same
/// attempt. If the first try did reach the server, the retry then gets that
/// booking back instead of making a second one.
///
/// Kept in memory only: after the app is killed, the next try is a new
/// attempt.
class PendingBookingKeys {
  PendingBookingKeys({this._newKey = generateIdempotencyKey});

  final String Function() _newKey;
  final Map<String, String> _byTrip = {};

  /// The key of the attempt in progress on [tripId], or a new one.
  String forTrip(String tripId) => _byTrip.putIfAbsent(tripId, _newKey);

  /// Ends the attempt on [tripId]: the next booking there is a new one.
  void finish(String tripId) => _byTrip.remove(tripId);
}
