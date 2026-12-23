import 'dart:math';

import '../util/clock.dart';
import '../util/ist.dart';
import '../util/validators.dart';
import 'api_exception.dart';
import 'models.dart';
import 'shuttle_api.dart';

/// In-memory backend that behaves like a slow, unreliable network.
///
/// Every call waits a random time between [minDelay] and [maxDelay], then
/// fails with a network error at [failureRate]. Data lives only in memory and
/// is seeded on creation: 3 routes with trips for today and the next 6 days.
class MockShuttleApi implements ShuttleApi {
  MockShuttleApi({
    this.failureRate = 0.2,
    this.minDelay = const Duration(milliseconds: 200),
    this.maxDelay = const Duration(milliseconds: 1500),
    this.clock = const Clock(),
    Random? random,
  }) : _random = random ?? Random() {
    _seed();
  }

  /// Chance (0–1) that a call throws a network error. Mutable so tests and
  /// demos can switch failures on and off.
  double failureRate;

  final Duration minDelay;
  final Duration maxDelay;
  final Clock clock;
  final Random _random;

  static const int busCapacity = 40;
  static const int daysOfService = 7;

  /// Departure hours (IST) of the buses run every day on every route.
  static const List<int> departureHours = [4, 6, 8, 10, 12, 14, 16, 18, 20, 22];

  /// Seats still free on each departure when the app starts. Fixed rather
  /// than random so the demo and tests are repeatable; 0 means full.
  static const List<int> seededRemaining = [40, 0, 22, 10, 3, 18, 0, 32, 12, 40];

  static const List<ShuttleRoute> routes = [
    ShuttleRoute(id: 'NLK-PMB', name: 'Nilakkal – Pamba'),
    ShuttleRoute(id: 'ERU-PMB', name: 'Erumeli – Pamba'),
    ShuttleRoute(id: 'PTA-PMB', name: 'Pathanamthitta – Pamba'),
  ];

  final Map<String, _TripRecord> _trips = {};
  final Map<String, Booking> _bookings = {};
  int _nextBookingNumber = 1;

  void _seed() {
    final today = istDateOf(clock.now());
    for (final route in routes) {
      for (var day = 0; day < daysOfService; day++) {
        // Pathanamthitta buses run on alternate days, so some dates are empty.
        if (route.id == 'PTA-PMB' && day.isOdd) continue;
        final date = today.add(Duration(days: day));
        for (var slot = 0; slot < departureHours.length; slot++) {
          final hour = departureHours[slot];
          final id = '${route.id}-${date.year}${_two(date.month)}'
              '${_two(date.day)}-${_two(hour)}00';
          _trips[id] = _TripRecord(
            id: id,
            route: route,
            departure: istToUtc(date, hour, 0),
            remaining: seededRemaining[slot],
          );
        }
      }
    }
  }

  Future<void> _simulateNetwork() async {
    final delay = minDelay + (maxDelay - minDelay) * _random.nextDouble();
    await Future<void>.delayed(delay);
    if (_random.nextDouble() < failureRate) {
      throw const ApiException.network();
    }
  }

  @override
  Future<List<ShuttleRoute>> getRoutes() async {
    await _simulateNetwork();
    return List.unmodifiable(routes);
  }

  @override
  Future<List<Trip>> getTrips(String routeId, DateTime date) async {
    await _simulateNetwork();
    if (!routes.any((r) => r.id == routeId)) {
      throw const ApiException(ApiErrorCode.notFound, 'Unknown route.');
    }
    final trips = _trips.values
        .where((t) =>
            t.route.id == routeId && isSameDay(istDateOf(t.departure), date))
        .map((t) => t.toTrip())
        .toList()
      ..sort((a, b) => a.departure.compareTo(b.departure));
    return trips;
  }

  @override
  Future<Booking> createBooking(BookingRequest request) async {
    await _simulateNetwork();
    final trip = _trips[request.tripId];
    if (trip == null) {
      throw const ApiException(ApiErrorCode.notFound, 'This bus was not found.');
    }
    // The server re-checks everything: the counters sell the same seats.
    if (!isValidName(request.name) || !isValidPhone(request.phone)) {
      throw const ApiException(
          ApiErrorCode.invalidRequest, 'Check the name and phone number.');
    }
    if (request.seats < 1 || request.seats > maxSeatsPerBooking) {
      throw const ApiException(ApiErrorCode.invalidRequest,
          'You can book 1 to $maxSeatsPerBooking seats at a time.');
    }
    if (!trip.departure.isAfter(clock.now())) {
      throw const ApiException(
          ApiErrorCode.tripDeparted, 'This bus has already left.');
    }
    if (trip.remaining == 0) {
      throw const ApiException(ApiErrorCode.tripFull, 'This bus is full.');
    }
    if (request.seats > trip.remaining) {
      final left = trip.remaining == 1 ? '1 seat is' : '${trip.remaining} seats are';
      throw ApiException(ApiErrorCode.notEnoughSeats,
          'Only $left left on this bus. Choose fewer seats.');
    }

    trip.remaining -= request.seats;
    final booking = Booking(
      id: 'TDB${(_nextBookingNumber++).toString().padLeft(5, '0')}',
      tripId: trip.id,
      routeId: trip.route.id,
      routeName: trip.route.name,
      departure: trip.departure,
      name: request.name.trim(),
      phone: request.phone.trim(),
      seats: request.seats,
      status: BookingStatus.confirmed,
    );
    _bookings[booking.id] = booking;
    return booking;
  }

  @override
  Future<List<Booking>> getBookings(String phone) async {
    await _simulateNetwork();
    return _bookings.values.where((b) => b.phone == phone.trim()).toList()
      ..sort((a, b) => a.departure.compareTo(b.departure));
  }

  @override
  Future<Booking> cancelBooking(String bookingId) async {
    await _simulateNetwork();
    final booking = _bookings[bookingId];
    if (booking == null) {
      throw const ApiException(
          ApiErrorCode.notFound, 'This booking was not found.');
    }
    if (booking.status == BookingStatus.cancelled) return booking;
    final trip = _trips[booking.tripId]!;
    if (!trip.departure.isAfter(clock.now())) {
      throw const ApiException(ApiErrorCode.tripDeparted,
          "This bus has already left, so the booking can't be cancelled.");
    }
    trip.remaining += booking.seats;
    final cancelled = booking.copyWith(status: BookingStatus.cancelled);
    _bookings[bookingId] = cancelled;
    return cancelled;
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

/// Server-side trip row; [remaining] changes as seats are sold and released.
class _TripRecord {
  _TripRecord({
    required this.id,
    required this.route,
    required this.departure,
    required this.remaining,
  });

  final String id;
  final ShuttleRoute route;
  final DateTime departure;
  int remaining;

  Trip toTrip() => Trip(
        id: id,
        routeId: route.id,
        departure: departure,
        capacity: MockShuttleApi.busCapacity,
        remainingSeats: remaining,
      );
}
