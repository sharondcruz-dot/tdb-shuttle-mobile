import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/api_exception.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/api/shuttle_api.dart';
import 'package:tdb_shuttle_mobile/state/booking_form_controller.dart';
import 'package:tdb_shuttle_mobile/state/pending_booking_keys.dart';

/// Records every booking request, and answers each one when the test says so.
class RecordingApi implements ShuttleApi {
  final List<BookingRequest> requests = [];
  final List<Completer<Booking>> _replies = [];

  @override
  Future<Booking> createBooking(BookingRequest request) {
    requests.add(request);
    final reply = Completer<Booking>();
    _replies.add(reply);
    return reply.future;
  }

  void succeed(int call) => _replies[call].complete(_booking(requests[call]));

  void fail(int call, [ApiException error = const ApiException.network()]) =>
      _replies[call].completeError(error);

  Booking _booking(BookingRequest r) => Booking(
    id: 'TDB0000${requests.indexOf(r) + 1}',
    tripId: r.tripId,
    routeId: 'NLK-PMB',
    routeName: 'Nilakkal – Pamba',
    departure: DateTime.utc(2026, 12, 23, 4, 30),
    name: r.name,
    phone: r.phone,
    seats: r.seats,
    status: BookingStatus.confirmed,
  );

  @override
  Future<List<ShuttleRoute>> getRoutes() => throw UnimplementedError();

  @override
  Future<List<Trip>> getTrips(String routeId, DateTime date) =>
      throw UnimplementedError();

  @override
  Future<List<Booking>> getBookings(String phone) => throw UnimplementedError();

  @override
  Future<Booking> cancelBooking(String bookingId) => throw UnimplementedError();
}

void main() {
  late RecordingApi api;
  late PendingBookingKeys keys;
  late BookingFormController controller;
  var keyCount = 0;

  setUp(() {
    api = RecordingApi();
    keyCount = 0;
    keys = PendingBookingKeys(newKey: () => 'key-${++keyCount}');
    controller = BookingFormController(api: api, keys: keys);
  });

  Future<Booking?> submit({
    String tripId = 'trip-1',
    String name = 'Ravi Kumar',
    int seats = 1,
  }) => controller.submit(
    tripId: tripId,
    name: name,
    phone: '9876543210',
    seats: seats,
  );

  test(
    'a second tap while the first request is in flight sends nothing',
    () async {
      final first = submit();
      final second = submit();

      expect(await second, isNull);
      expect(api.requests, hasLength(1));

      api.succeed(0);
      expect((await first)!.id, 'TDB00001');
      expect(
        controller.error,
        isNull,
        reason: 'ignoring a tap is not an error',
      );
    },
  );

  test('taps are accepted again once the request has finished', () async {
    final first = submit();
    api.fail(0);
    await first;

    final second = submit();

    expect(api.requests, hasLength(2));
    api.succeed(1);
    await second;
  });

  test('is submitting only while a request is in flight', () async {
    expect(controller.isSubmitting, isFalse);
    final pending = submit();
    expect(controller.isSubmitting, isTrue);
    api.succeed(0);
    await pending;
    expect(controller.isSubmitting, isFalse);
  });

  test(
    'a failure is kept for the screen, and cleared by the next try',
    () async {
      final first = submit();
      api.fail(0);
      expect(await first, isNull);
      expect(controller.error, isA<ApiException>());

      final retry = submit();
      expect(controller.error, isNull);
      api.succeed(1);
      await retry;
    },
  );

  test('a retry of the same details reuses the key', () async {
    final first = submit();
    api.fail(0);
    await first;

    final retry = submit();
    api.succeed(1);
    await retry;

    expect(api.requests.map((r) => r.idempotencyKey), ['key-1', 'key-1']);
  });

  test('details changed after an error are sent under the same key', () async {
    // If the first try was booked, the server must see these as the same
    // attempt so it can refuse them instead of booking again.
    final first = submit(seats: 1);
    api.fail(0);
    await first;

    final changed = submit(seats: 2);
    api.succeed(1);
    await changed;

    expect(api.requests.map((r) => r.idempotencyKey), ['key-1', 'key-1']);
  });

  test('when the server says the earlier try was booked, the pilgrim is told '
      'and booking again is a new attempt', () async {
    final first = submit(seats: 1);
    api.fail(0); // the reply was lost; the server booked it
    await first;

    final changed = submit(seats: 2);
    api.fail(
      1,
      const ApiException(ApiErrorCode.idempotencyKeyReused, 'already booked'),
    );
    expect(await changed, isNull);
    expect(
      controller.error,
      isA<ApiException>().having(
        (e) => e.code,
        'code',
        ApiErrorCode.idempotencyKeyReused,
      ),
    );

    final deliberate = submit(seats: 2);
    api.succeed(2);
    await deliberate;

    expect(api.requests.map((r) => r.idempotencyKey), [
      'key-1',
      'key-1',
      'key-2',
    ]);
  });

  test(
    'the key outlives the form, so reopening it resumes the attempt',
    () async {
      final first = submit();
      api.fail(0);
      await first;
      controller.dispose(); // the pilgrim backs out

      final reopened = BookingFormController(api: api, keys: keys);
      final retry = reopened.submit(
        tripId: 'trip-1',
        name: 'Ravi Kumar',
        phone: '9876543210',
        seats: 1,
      );
      api.succeed(1);
      await retry;

      expect(api.requests.map((r) => r.idempotencyKey), ['key-1', 'key-1']);
    },
  );

  test('each trip has its own attempt', () async {
    final first = submit(tripId: 'trip-1');
    api.fail(0);
    await first;

    final other = submit(tripId: 'trip-2');
    api.succeed(1);
    await other;

    expect(api.requests.map((r) => r.idempotencyKey), ['key-1', 'key-2']);
  });

  test('after a success the next booking gets a new key', () async {
    final first = submit();
    api.succeed(0);
    await first;

    final next = submit();
    api.succeed(1);
    await next;

    expect(api.requests.map((r) => r.idempotencyKey), ['key-1', 'key-2']);
  });

  test('a reply that arrives after the screen closed is harmless', () async {
    final pending = submit();
    controller.dispose();

    api.succeed(0);

    expect(await pending, isNotNull);
  });
}
