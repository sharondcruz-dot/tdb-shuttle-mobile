import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/api_exception.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';
import 'package:tdb_shuttle_mobile/util/ist.dart';

// 23 Dec 2026, 09:00 IST: the 4, 6 and 8 AM buses have already left.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));
final today = DateTime.utc(2026, 12, 23);

MockShuttleApi instantApi({double failureRate = 0}) => MockShuttleApi(
      failureRate: failureRate,
      minDelay: Duration.zero,
      maxDelay: Duration.zero,
      clock: clock,
    );

Future<Trip> tripAt(MockShuttleApi api, DateTime date, String time) async {
  final trips = await api.getTrips('NLK-PMB', date);
  return trips.firstWhere((t) => formatIstTime(t.departure) == time);
}

BookingRequest request(Trip trip, {int seats = 1}) => BookingRequest(
      tripId: trip.id,
      name: 'Ravi Kumar',
      phone: '9876543210',
      seats: seats,
    );

void main() {
  test('seeds at least 3 routes with trips for 7 days only', () async {
    final api = instantApi();
    expect(await api.getRoutes(), hasLength(greaterThanOrEqualTo(3)));
    for (var day = 0; day < 7; day++) {
      final trips = await api.getTrips('NLK-PMB', today.add(Duration(days: day)));
      expect(trips, isNotEmpty, reason: 'day $day');
    }
    expect(await api.getTrips('NLK-PMB', today.add(const Duration(days: 7))),
        isEmpty);
  });

  test('seeds some full trips and some departed trips', () async {
    final trips = await instantApi().getTrips('NLK-PMB', today);
    final now = clock.now();
    expect(trips.where((t) => t.isFull), isNotEmpty);
    expect(trips.where((t) => t.hasDeparted(now)), isNotEmpty);
    expect(trips.where((t) => t.isBookable(now)), isNotEmpty);
  });

  test('booking reduces the remaining seats', () async {
    final api = instantApi();
    final trip = await tripAt(api, today, '10:00 AM');
    expect(trip.remainingSeats, 10);

    final booking = await api.createBooking(request(trip, seats: 3));

    expect(booking.status, BookingStatus.confirmed);
    expect((await tripAt(api, today, '10:00 AM')).remainingSeats, 7);
  });

  test('rejects more seats than remain', () async {
    final api = instantApi();
    final trip = await tripAt(api, today, '12:00 PM'); // 3 seats left
    await expectLater(
      api.createBooking(request(trip, seats: 4)),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', ApiErrorCode.notEnoughSeats)),
    );
  });

  test('rejects full and departed trips', () async {
    final api = instantApi();
    final full = await tripAt(api, today, '4:00 PM');
    final departed = await tripAt(api, today, '4:00 AM');
    await expectLater(api.createBooking(request(full)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.tripFull)));
    await expectLater(api.createBooking(request(departed)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.tripDeparted)));
  });

  test('lists bookings by phone and cancelling releases the seats', () async {
    final api = instantApi();
    final trip = await tripAt(api, today, '10:00 AM');
    final booking = await api.createBooking(request(trip, seats: 2));

    expect(await api.getBookings('9876543210'), hasLength(1));
    expect(await api.getBookings('9000000000'), isEmpty);

    final cancelled = await api.cancelBooking(booking.id);
    expect(cancelled.status, BookingStatus.cancelled);
    expect((await tripAt(api, today, '10:00 AM')).remainingSeats, 10);
  });

  test('throws a retryable network error at the failure rate', () async {
    await expectLater(
      instantApi(failureRate: 1).getRoutes(),
      throwsA(isA<ApiException>().having((e) => e.isRetryable, 'retryable', true)),
    );
  });

  group('IST helpers', () {
    test('format times in IST whatever the device time zone', () {
      expect(formatIstTime(DateTime.utc(2026, 12, 23, 4, 30)), '10:00 AM');
    });

    test('a late-evening UTC instant is already the next IST day', () {
      expect(istDateOf(DateTime.utc(2026, 12, 23, 19)), DateTime.utc(2026, 12, 24));
    });
  });
}
