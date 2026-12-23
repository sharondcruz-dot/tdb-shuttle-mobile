import 'models.dart';

/// The shuttle booking backend. Every call can fail with an `ApiException`.
///
/// The app only depends on this interface, so tests can swap in a fake with
/// controlled timing.
abstract interface class ShuttleApi {
  Future<List<ShuttleRoute>> getRoutes();

  /// Trips on [routeId] departing on the IST calendar date of [date]
  /// (only year, month and day are used).
  Future<List<Trip>> getTrips(String routeId, DateTime date);

  Future<Booking> createBooking(BookingRequest request);

  Future<List<Booking>> getBookings(String phone);

  Future<Booking> cancelBooking(String bookingId);
}
