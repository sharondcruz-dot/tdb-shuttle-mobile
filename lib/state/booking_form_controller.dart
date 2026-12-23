import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';
import '../util/idempotency_key.dart';

/// Sends one booking request and tracks whether it is in flight or failed.
///
/// Two things keep a pilgrim on a slow network from booking twice:
/// - only one request is in flight at a time; a second tap is ignored;
/// - a retry after an error carries the same idempotency key as the first
///   try, so if that try did reach the server, the server answers with the
///   booking it already made instead of making another.
class BookingFormController extends ChangeNotifier {
  BookingFormController({
    required this._api,
    this._newKey = generateIdempotencyKey,
  });

  final ShuttleApi _api;
  final String Function() _newKey;

  bool _submitting = false;
  Object? _error;
  bool _disposed = false;

  // The key of the last attempt that did not succeed, and the details it was
  // sent with. The same details are retried under the same key; changed
  // details are a different booking and get a new one.
  String? _key;
  String? _keyedDetails;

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
        idempotencyKey: _keyFor('$tripId|$name|$phone|$seats'),
      ));
      _key = null; // Done; the next booking is a new attempt.
      return booking;
    } on Exception catch (e) {
      _error = e;
      return null;
    } finally {
      _submitting = false;
      _notify();
    }
  }

  String _keyFor(String details) {
    if (_key == null || _keyedDetails != details) {
      _key = _newKey();
      _keyedDetails = details;
    }
    return _key!;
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
