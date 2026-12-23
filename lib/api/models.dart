class ShuttleRoute {
  const ShuttleRoute({required this.id, required this.name});

  /// Short code used in links, for example `NLK-PMB`.
  final String id;

  /// Display name, for example `Nilakkal – Pamba`.
  final String name;
}

class Trip {
  const Trip({
    required this.id,
    required this.routeId,
    required this.departure,
    required this.capacity,
    required this.remainingSeats,
  });

  final String id;
  final String routeId;

  /// Departure instant, in UTC. Convert with `util/ist.dart` to display.
  final DateTime departure;

  final int capacity;
  final int remainingSeats;

  bool get isFull => remainingSeats <= 0;

  bool hasDeparted(DateTime now) => !departure.isAfter(now);

  bool isBookable(DateTime now) => !isFull && !hasDeparted(now);

  Trip copyWith({int? remainingSeats}) => Trip(
        id: id,
        routeId: routeId,
        departure: departure,
        capacity: capacity,
        remainingSeats: remainingSeats ?? this.remainingSeats,
      );
}

class BookingRequest {
  const BookingRequest({
    required this.tripId,
    required this.name,
    required this.phone,
    required this.seats,
    this.idempotencyKey,
  });

  final String tripId;
  final String name;
  final String phone;
  final int seats;

  /// Identifies one booking attempt. The server books a given key once and
  /// answers any repeat of it with the same booking, so the app can retry
  /// after an error without risking a second booking. Null for callers that
  /// don't retry.
  final String? idempotencyKey;
}

enum BookingStatus { confirmed, cancelled }

class Booking {
  const Booking({
    required this.id,
    required this.tripId,
    required this.routeId,
    required this.routeName,
    required this.departure,
    required this.name,
    required this.phone,
    required this.seats,
    required this.status,
  });

  final String id;
  final String tripId;
  final String routeId;
  final String routeName;

  /// Departure instant of the booked trip, in UTC.
  final DateTime departure;

  final String name;
  final String phone;
  final int seats;
  final BookingStatus status;

  /// Once the bus has left, the booking can no longer be cancelled.
  bool hasDeparted(DateTime now) => !departure.isAfter(now);

  Booking copyWith({BookingStatus? status}) => Booking(
        id: id,
        tripId: tripId,
        routeId: routeId,
        routeName: routeName,
        departure: departure,
        name: name,
        phone: phone,
        seats: seats,
        status: status ?? this.status,
      );
}
