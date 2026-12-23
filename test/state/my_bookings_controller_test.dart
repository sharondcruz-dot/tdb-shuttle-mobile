import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/api_exception.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/api/shuttle_api.dart';
import 'package:tdb_shuttle_mobile/state/load.dart';
import 'package:tdb_shuttle_mobile/state/my_bookings_controller.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';

// 23 Dec 2026, 09:00 IST.
final now = DateTime.utc(2026, 12, 23, 3, 30);

Booking booking(String id, {Duration fromNow = const Duration(hours: 1)}) =>
    Booking(
      id: id,
      tripId: 'trip-$id',
      routeId: 'NLK-PMB',
      routeName: 'Nilakkal – Pamba',
      departure: now.add(fromNow),
      name: 'Ravi Kumar',
      phone: '9876543210',
      seats: 2,
      status: BookingStatus.confirmed,
    );

/// Answers each call only when the test says so.
class ControlledApi implements ShuttleApi {
  final lookups = <({String phone, Completer<List<Booking>> reply})>[];
  final cancels = <({String id, Completer<Booking> reply})>[];

  @override
  Future<List<Booking>> getBookings(String phone) {
    final reply = Completer<List<Booking>>();
    lookups.add((phone: phone, reply: reply));
    return reply.future;
  }

  @override
  Future<Booking> cancelBooking(String bookingId) {
    final reply = Completer<Booking>();
    cancels.add((id: bookingId, reply: reply));
    return reply.future;
  }

  @override
  Future<List<ShuttleRoute>> getRoutes() => throw UnimplementedError();

  @override
  Future<List<Trip>> getTrips(String routeId, DateTime date) =>
      throw UnimplementedError();

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      throw UnimplementedError();
}

void main() {
  late ControlledApi api;
  late MyBookingsController controller;

  setUp(() {
    api = ControlledApi();
    controller = MyBookingsController(api: api, clock: Clock(() => now));
  });

  /// Loads [list] for the default phone.
  Future<void> loaded(List<Booking> list) async {
    final load = controller.load('9876543210');
    api.lookups.last.reply.complete(list);
    await load;
  }

  BookingStatus statusOf(String id) =>
      (controller.bookings! as Loaded<List<Booking>>).value
          .singleWhere((b) => b.id == id)
          .status;

  test('a late reply for an earlier phone number is ignored', () async {
    final first = controller.load('9000000001');
    final second = controller.load('9876543210');
    api.lookups[1].reply.complete([booking('B2')]);
    await second;
    api.lookups[0].reply.complete([booking('B1')]);
    await first;

    expect(controller.phone, '9876543210');
    expect(
      (controller.bookings! as Loaded<List<Booking>>).value.map((b) => b.id),
      ['B2'],
    );
  });

  test(
    'a cancelled booking shows as cancelled before the server answers',
    () async {
      await loaded([booking('B1')]);

      final cancel = controller.cancel(booking('B1'));

      expect(statusOf('B1'), BookingStatus.cancelled);
      expect(controller.isCancelling('B1'), isTrue);

      api.cancels.single.reply.complete(
        booking('B1').copyWith(status: BookingStatus.cancelled),
      );
      expect(await cancel, isTrue);
      expect(statusOf('B1'), BookingStatus.cancelled);
      expect(controller.isCancelling('B1'), isFalse);
      expect(controller.cancelError('B1'), isNull);
    },
  );

  test(
    'a failed cancel returns the booking to booked and keeps the error',
    () async {
      await loaded([booking('B1')]);

      final cancel = controller.cancel(booking('B1'));
      api.cancels.single.reply.completeError(const ApiException.network());

      expect(await cancel, isFalse);
      expect(statusOf('B1'), BookingStatus.confirmed);
      expect(controller.canCancel(booking('B1')), isTrue);
      expect(
        controller.cancelError('B1'),
        isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.network),
      );
    },
  );

  test('only a cancellation the server confirms is passed on', () async {
    final passedOn = <String>[];
    controller = MyBookingsController(
      api: api,
      clock: Clock(() => now),
      onCancelled: (b) => passedOn.add(b.id),
    );
    await loaded([booking('B1'), booking('B2')]);

    final failed = controller.cancel(booking('B1'));
    api.cancels[0].reply.completeError(const ApiException.network());
    await failed;
    final done = controller.cancel(booking('B2'));
    api.cancels[1].reply.complete(
      booking('B2').copyWith(status: BookingStatus.cancelled),
    );
    await done;

    expect(passedOn, ['B2']);
  });

  group('looking up the same number again', () {
    Future<void> failedCancel(String id) async {
      final cancel = controller.cancel(booking(id));
      api.cancels.last.reply.completeError(const ApiException.network());
      await cancel;
    }

    test('keeps the list on screen while it refreshes', () async {
      await loaded([booking('B1')]);

      unawaited(controller.reload());

      expect(controller.bookings, isA<Loaded<List<Booking>>>());
    });

    test('keeps the error of a cancel that did not go through', () async {
      await loaded([booking('B1')]);
      await failedCancel('B1');

      await loaded([booking('B1')]);

      expect(controller.cancelError('B1'), isNotNull);
    });

    test('drops the error once the server shows it cancelled', () async {
      await loaded([booking('B1')]);
      await failedCancel('B1'); // the reply was lost; it did go through

      await loaded([booking('B1').copyWith(status: BookingStatus.cancelled)]);

      expect(controller.cancelError('B1'), isNull);
    });

    test('a different number starts afresh', () async {
      await loaded([booking('B1')]);
      await failedCancel('B1');

      unawaited(controller.load('9000000001'));

      expect(controller.bookings, isA<Loading<List<Booking>>>());
      expect(controller.cancelError('B1'), isNull);
    });
  });

  test('trying again clears the earlier error', () async {
    await loaded([booking('B1')]);
    final failed = controller.cancel(booking('B1'));
    api.cancels.single.reply.completeError(const ApiException.network());
    await failed;

    unawaited(controller.cancel(booking('B1')));

    expect(controller.cancelError('B1'), isNull);
    expect(api.cancels, hasLength(2));
  });

  test('a second tap while cancelling sends nothing', () async {
    await loaded([booking('B1')]);

    unawaited(controller.cancel(booking('B1')));
    expect(await controller.cancel(booking('B1')), isFalse);

    expect(api.cancels, hasLength(1));
  });

  test('a booking whose bus has left cannot be cancelled', () async {
    final departed = booking('B1', fromNow: const Duration(minutes: -5));
    await loaded([departed]);

    expect(controller.canCancel(departed), isFalse);
    expect(await controller.cancel(departed), isFalse);
    expect(api.cancels, isEmpty);
    expect(statusOf('B1'), BookingStatus.confirmed);
  });

  test(
    'a refresh that lands mid-cancel keeps showing it as cancelled',
    () async {
      await loaded([booking('B1')]);
      final cancel = controller.cancel(booking('B1'));

      final refresh = controller.reload();
      api.lookups.last.reply.complete([booking('B1')]); // not cancelled yet
      await refresh;
      expect(statusOf('B1'), BookingStatus.cancelled);

      api.cancels.single.reply.completeError(const ApiException.network());
      await cancel;
      expect(statusOf('B1'), BookingStatus.confirmed);
    },
  );

  test('a list fetched before the cancel went through cannot bring the '
      'booking back', () async {
    await loaded([booking('B1')]);

    final refresh = controller.reload(); // sent before the cancel
    final cancel = controller.cancel(booking('B1'));
    api.cancels.single.reply.complete(
      booking('B1').copyWith(status: BookingStatus.cancelled),
    );
    await cancel;
    api.lookups.last.reply.complete([booking('B1')]); // arrives late
    await refresh;

    expect(statusOf('B1'), BookingStatus.cancelled);
  });

  test('a cancel that finishes after dispose is harmless', () async {
    await loaded([booking('B1')]);
    final cancel = controller.cancel(booking('B1'));
    controller.dispose();

    api.cancels.single.reply.completeError(const ApiException.network());
    expect(await cancel, isFalse);
  });
}
