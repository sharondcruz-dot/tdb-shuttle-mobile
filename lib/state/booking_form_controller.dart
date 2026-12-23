import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import '../api/models.dart';
import '../api/shuttle_api.dart';
import 'pending_booking_keys.dart';

/// Sends one booking request and tracks whether it is in flight or failed.
///
/// Two things keep a pilgrim on a slow network from booking twice:
/// - only one request is in flight at a time; a second tap is ignored;
/// - every try on a trip carries the same idempotency key until one clearly
///   succeeds (see [PendingBookingKeys]), so a retry after an error can't
///   make a second booking if the first try did reach the server.
///
/// The key is kept even if the pilgrim edits the form after an error. If
/// the earlier try was booked, the server refuses the changed details
/// (`idempotencyKeyReused`); that refusal is the only sign the earlier
/// booking exists, so the pilgrim is told, and only a further tap books
/// again, deliberately, under a new key.
class BookingFormController extends ChangeNotifier {
  BookingFormController({required this._api, required this._keys});

  final ShuttleApi _api;
  final PendingBookingKeys _keys;

  bool _submitting = false;
  Object? _error;
  bool _disposed = false;

  bool get isSubmitting => _submitting;

  /// The last failure, cleared when the pilgrim tries again.
  Object? get error => _error;

  /// Returns the booking, or null if it failed (see [error]) or if another
  /// request is already in flight. In that last case nothing changes: the
  /// tap that started the first request will report its result.
  Future<Booking?> submit({
    required String tripId,
    required String name,
    required String phone,
    required int seats,
  }) async {
    // Set before the first await, so two taps in the same frame can't both
    // get past this line.
    if (_submitting) return null;
    _submitting = true;
    _error = null;
    _notify();
    try {
      final booking = await _api.createBooking(BookingRequest(
        tripId: tripId,
        name: name,
        phone: phone,
        seats: seats,
        idempotencyKey: _keys.forTrip(tripId),
      ));
      _keys.finish(tripId); // Done; the next booking is a new attempt.
      return booking;
    } on ApiException catch (e) {
      // The earlier try was booked with other details. The pilgrim has now
      // been told; if they book again, it is a new booking on purpose.
      if (e.code == ApiErrorCode.idempotencyKeyReused) _keys.finish(tripId);
      _error = e;
      return null;
    } on Exception catch (e) {
      _error = e;
      return null;
    } finally {
      _submitting = false;
      _notify();
    }
  }

  // The screen can close while a request is in flight.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
