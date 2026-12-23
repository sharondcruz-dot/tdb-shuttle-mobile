import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';

/// Sends one booking request and tracks whether it is in flight or failed.
class BookingFormController extends ChangeNotifier {
  BookingFormController({required this._api});

  final ShuttleApi _api;

  bool _submitting = false;
  Object? _error;
  bool _disposed = false;

  bool get isSubmitting => _submitting;

  /// The last failure, cleared when the pilgrim tries again.
  Object? get error => _error;

  /// Returns the booking, or null if it failed (see [error]).
  Future<Booking?> submit(BookingRequest request) async {
    _submitting = true;
    _error = null;
    _notify();
    try {
      return await _api.createBooking(request);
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
