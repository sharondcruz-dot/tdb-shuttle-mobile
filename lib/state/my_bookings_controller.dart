import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';
import '../util/clock.dart';
import 'load.dart';

/// A pilgrim's bookings, looked up by phone number, and cancelling them.
///
/// Cancelling is optimistic: the booking shows as cancelled the moment the
/// pilgrim confirms, and goes back to booked, with an error, if the server
/// doesn't confirm it.
///
/// The fetched list is only ever what the server last said. Cancellations
/// are laid over it by booking id: [_cancelling] while the request is out,
/// [_cancelled] once the server has confirmed. So undoing a failed
/// cancellation is just forgetting the id, and a list fetched before a
/// cancellation went through can't bring the booking back (a cancelled
/// booking never becomes active again).
///
/// Lives as long as the app, so a cancellation still sending when the
/// pilgrim leaves the screen shows its real outcome when they come back.
class MyBookingsController extends ChangeNotifier {
  MyBookingsController({
    required this._api,
    required this._clock,
    this._onCancelled,
  });

  final ShuttleApi _api;
  final Clock _clock;

  /// Told of each cancellation the server confirms, so the trip list can
  /// fetch the freed seats.
  final void Function(Booking cancelled)? _onCancelled;

  String? _phone;
  Load<List<Booking>>? _bookings;
  int _request = 0;
  final Set<String> _cancelling = {};
  final Set<String> _cancelled = {};
  final Map<String, Object> _cancelErrors = {};
  bool _disposed = false;

  /// The phone number last looked up, or null before the first search.
  String? get phone => _phone;

  /// The bookings for [phone] with cancellations applied, or null before
  /// the first search.
  Load<List<Booking>>? get bookings => switch (_bookings) {
    Loaded(value: final list) => Loaded([
      for (final booking in list)
        _cancelling.contains(booking.id) || _cancelled.contains(booking.id)
            ? booking.copyWith(status: BookingStatus.cancelled)
            : booking,
    ]),
    final other => other,
  };

  /// Whether [bookingId] is shown as cancelled but the server hasn't
  /// answered yet.
  bool isCancelling(String bookingId) => _cancelling.contains(bookingId);

  /// Why the last cancellation of [bookingId] failed, if it did.
  Object? cancelError(String bookingId) => _cancelErrors[bookingId];

  /// Whether [booking] (as shown in [bookings]) still has a cancel action.
  bool canCancel(Booking booking) =>
      booking.status == BookingStatus.confirmed &&
      !booking.hasDeparted(_clock.now());

  /// Looks up the bookings for [phone]. A reply for an earlier lookup that
  /// arrives late is ignored.
  ///
  /// Looking up the same number again keeps the list on screen while it
  /// refreshes, and keeps the errors of cancellations that didn't go
  /// through: a pilgrim who left while one was failing must still see why
  /// the booking is active when they come back.
  Future<void> load(String phone) async {
    final request = ++_request;
    final samePhone = phone == _phone;
    _phone = phone;
    if (!samePhone) _cancelErrors.clear();
    if (!samePhone || _bookings is! Loaded) _bookings = const Loading();
    _notify();
    try {
      final list = await _api.getBookings(phone);
      if (request != _request) return;
      _bookings = Loaded(list);
      // A cancel whose reply was lost may have gone through after all.
      for (final booking in list) {
        if (booking.status == BookingStatus.cancelled) {
          _cancelErrors.remove(booking.id);
        }
      }
    } on Exception catch (e) {
      if (request != _request) return;
      _bookings = LoadFailed(e);
    }
    _notify();
  }

  /// Looks up the same phone number again, if there is one.
  Future<void> reload() async {
    if (_phone case final phone?) await load(phone);
  }

  /// Cancels [booking]. Returns whether the server confirmed it.
  Future<bool> cancel(Booking booking) async {
    final id = booking.id;
    if (_cancelling.contains(id) || _cancelled.contains(id)) return false;
    if (!canCancel(booking)) {
      // The bus may have left while the confirm dialog was open; a rebuild
      // shows the reason instead of the button.
      _notify();
      return false;
    }
    _cancelling.add(id);
    _cancelErrors.remove(id);
    _notify();
    try {
      final cancelled = await _api.cancelBooking(id);
      _cancelled.add(id);
      _onCancelled?.call(cancelled);
      return true;
    } on Exception catch (e) {
      // The reply may have been lost after the server cancelled it. Showing
      // it as booked is still the safe side: cancelling again is harmless,
      // and a refresh shows what the server holds.
      _cancelErrors[id] = e;
      return false;
    } finally {
      _cancelling.remove(id);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
