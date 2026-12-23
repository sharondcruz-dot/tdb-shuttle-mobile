import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/api/shuttle_api.dart';
import 'package:tdb_shuttle_mobile/navigation/trips_link.dart';
import 'package:tdb_shuttle_mobile/state/load.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/state/trip_search_controller.dart';
import 'package:tdb_shuttle_mobile/state/trip_selection.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';
import 'package:tdb_shuttle_mobile/util/ist.dart';

// 23 Dec 2026, 09:00 IST.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));
final today = DateTime.utc(2026, 12, 23);

MockShuttleApi instantApi() => MockShuttleApi(
  failureRate: 0,
  minDelay: Duration.zero,
  maxDelay: Duration.zero,
  clock: clock,
);

int seatsLeftAt(TripSearchController search, String time) {
  final trips = (search.trips! as Loaded<List<Trip>>).value;
  return trips
      .firstWhere((t) => formatIstTime(t.departure) == time)
      .remainingSeats;
}

List<Trip> shownTrips(TripSearchController search) =>
    (search.trips! as Loaded<List<Trip>>).value;

/// Answers getTrips only when the test says so, in any order, to recreate a
/// slow reply arriving after a faster, newer one.
class ControlledTripsApi implements ShuttleApi {
  final MockShuttleApi _data = instantApi();
  final Map<String, Completer<List<Trip>>> _pending = {};

  String _key(String routeId, DateTime date) =>
      '$routeId ${formatIsoDate(date)}';

  @override
  Future<List<ShuttleRoute>> getRoutes() => _data.getRoutes();

  @override
  Future<List<Trip>> getTrips(String routeId, DateTime date) =>
      (_pending[_key(routeId, date)] = Completer()).future;

  Future<void> reply(String routeId, DateTime date) async {
    _pending
        .remove(_key(routeId, date))!
        .complete(await _data.getTrips(routeId, date));
    await pumpEventQueue();
  }

  Future<void> fail(String routeId, DateTime date) async {
    _pending.remove(_key(routeId, date))!.completeError(Exception('timeout'));
    await pumpEventQueue();
  }

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      _data.createBooking(request);

  @override
  Future<List<Booking>> getBookings(String phone) => _data.getBookings(phone);

  @override
  Future<Booking> cancelBooking(String bookingId) =>
      _data.cancelBooking(bookingId);
}

void main() {
  group('quiet refresh', () {
    late MockShuttleApi api;
    late TripSearchController search;

    setUp(() async {
      api = instantApi();
      search = TripSearchController(
        api: api,
        clock: clock,
        store: MemorySelectionStore(),
      );
      await search.loadRoutes();
      search.selectRoute('NLK-PMB');
      await search.loadTrips();
    });

    test(
      'a quiet refresh shows seats sold elsewhere, e.g. at the counter',
      () async {
        expect(seatsLeftAt(search, '12:00 PM'), 3);
        final trips = await api.getTrips('NLK-PMB', search.selectedDate);
        final noon = trips.firstWhere(
          (t) => formatIstTime(t.departure) == '12:00 PM',
        );
        await api.createBooking(
          BookingRequest(
            tripId: noon.id,
            name: 'Counter sale',
            phone: '9000000000',
            seats: 2,
          ),
        );

        await search.refreshTripsQuietly();

        expect(seatsLeftAt(search, '12:00 PM'), 1);
      },
    );

    test('a failed quiet refresh keeps the current list on screen', () async {
      api.failureRate = 1;

      await search.refreshTripsQuietly();

      expect(search.trips, isA<Loaded<List<Trip>>>());
      expect(seatsLeftAt(search, '12:00 PM'), 3);
    });
  });

  group('out-of-order replies', () {
    late ControlledTripsApi api;
    late TripSearchController search;

    setUp(() async {
      api = ControlledTripsApi();
      search = TripSearchController(
        api: api,
        clock: clock,
        store: MemorySelectionStore(),
      );
      await search.loadRoutes();
    });

    test(
      'a slow reply for an earlier route does not overwrite the current one',
      () async {
        search.selectRoute('NLK-PMB');
        search.selectRoute('ERU-PMB');

        await api.reply('ERU-PMB', today);
        await api.reply('NLK-PMB', today); // the older, slower reply

        expect(search.selectedRouteId, 'ERU-PMB');
        expect(shownTrips(search).map((t) => t.routeId).toSet(), {'ERU-PMB'});
      },
    );

    test(
      'a slow reply for an earlier date does not overwrite the current one',
      () async {
        final tomorrow = today.add(const Duration(days: 1));
        search.selectRoute('NLK-PMB');
        search.selectDate(tomorrow);

        await api.reply('NLK-PMB', tomorrow);
        await api.reply('NLK-PMB', today);

        expect(shownTrips(search).map((t) => istDateOf(t.departure)).toSet(), {
          tomorrow,
        });
      },
    );

    test(
      'a slow reply never shows while the newer one is still loading',
      () async {
        search.selectRoute('NLK-PMB');
        search.selectRoute('ERU-PMB');

        await api.reply('NLK-PMB', today);
        expect(search.trips, isA<Loading<List<Trip>>>());

        await api.reply('ERU-PMB', today);
        expect(shownTrips(search).first.routeId, 'ERU-PMB');
      },
    );

    test(
      'a slow failure for an earlier route does not replace the list',
      () async {
        search.selectRoute('NLK-PMB');
        search.selectRoute('ERU-PMB');

        await api.reply('ERU-PMB', today);
        await api.fail('NLK-PMB', today);

        expect(shownTrips(search).first.routeId, 'ERU-PMB');
      },
    );
  });

  group('back through earlier selections', () {
    late TripSearchController search;

    setUp(() async {
      search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(),
      );
      await search.loadRoutes();
    });

    test('goes back through route and date changes in reverse order', () async {
      final tomorrow = today.add(const Duration(days: 1));
      expect(search.canGoBack, isFalse);

      search.selectRoute('NLK-PMB');
      search.selectDate(tomorrow);
      search.selectRoute('ERU-PMB');

      expect(search.goBack(), isTrue);
      expect(
        search.selection,
        TripSelection(routeId: 'NLK-PMB', date: tomorrow),
      );
      expect(search.goBack(), isTrue);
      expect(search.selection, TripSelection(routeId: 'NLK-PMB', date: today));
      expect(search.goBack(), isTrue);
      expect(search.selection, TripSelection(date: today));
      expect(search.trips, isNull);
      expect(search.goBack(), isFalse);
    });

    test('picking what is already selected adds no back step', () {
      search.selectRoute('NLK-PMB');
      search.selectRoute('NLK-PMB');
      search.selectDate(today);

      expect(search.goBack(), isTrue);
      expect(search.canGoBack, isFalse);
    });

    test('going back loads the trips for the earlier selection', () async {
      search.selectRoute('NLK-PMB');
      await pumpEventQueue();
      search.selectRoute('ERU-PMB');
      await pumpEventQueue();

      search.goBack();
      await pumpEventQueue();

      expect(shownTrips(search).first.routeId, 'NLK-PMB');
    });

    test('back to a date that went off sale overnight shows today', () async {
      var now = DateTime.utc(2026, 12, 23, 3, 30); // 23 Dec, 09:00 IST
      final overnight = TripSearchController(
        api: instantApi(),
        clock: Clock(() => now),
        store: MemorySelectionStore(),
      );
      await overnight.loadRoutes();
      overnight.selectRoute('NLK-PMB'); // on 23 Dec
      overnight.selectRoute('ERU-PMB');

      now = DateTime.utc(2026, 12, 24, 3, 30); // the next morning
      expect(overnight.goBack(), isTrue);

      expect(
        overnight.selection,
        TripSelection(routeId: 'NLK-PMB', date: DateTime.utc(2026, 12, 24)),
        reason: 'not the 23rd, whose buses have all left',
      );
    });

    test('back skips a step that no longer differs once rechecked', () async {
      var now = DateTime.utc(2026, 12, 23, 3, 30);
      final overnight = TripSearchController(
        api: instantApi(),
        clock: Clock(() => now),
        store: MemorySelectionStore(),
      );
      await overnight.loadRoutes();
      overnight.selectRoute('NLK-PMB');
      overnight.selectDate(DateTime.utc(2026, 12, 24));
      overnight.selectDate(DateTime.utc(2026, 12, 23));

      // Overnight the 23rd goes off sale and the 24th becomes today, so the
      // step back to the 24th would show what is already on screen.
      now = DateTime.utc(2026, 12, 24, 3, 30);
      overnight.selectDate(DateTime.utc(2026, 12, 24));
      expect(overnight.goBack(), isTrue);

      expect(overnight.selection.routeId, isNull);
    });

    test('back to a route found to be unknown clears the route', () async {
      final early = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(),
      );
      early.openLink(
        TripsLink.tryParse(Uri.parse('tdbshuttle://trips?route=XYZ-PMB'))!,
      );
      early.selectDate(today.add(const Duration(days: 1)));
      await early.start(); // routes load; XYZ-PMB is unknown

      expect(early.goBack(), isTrue);

      expect(early.selection, TripSelection(date: today));
    });
  });

  group('saved selection', () {
    test('every change is saved', () async {
      final store = MemorySelectionStore();
      final search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: store,
      );
      final tomorrow = today.add(const Duration(days: 1));

      search.selectRoute('PTA-PMB');
      search.selectDate(tomorrow);

      expect(store.saved, TripSelection(routeId: 'PTA-PMB', date: tomorrow));
    });

    test('a saved selection is restored at start', () async {
      final saved = TripSelection(
        routeId: 'ERU-PMB',
        date: today.add(const Duration(days: 2)),
      );
      final search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(saved),
      );

      await search.start();

      expect(search.selection, saved);
      expect(shownTrips(search).first.routeId, 'ERU-PMB');
      expect(search.canGoBack, isFalse);
    });

    test('a failed save is ignored and the selection still changes', () async {
      final search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: FailingSelectionStore(),
      );
      await search.loadRoutes();

      search.selectRoute('NLK-PMB');
      await pumpEventQueue(); // an unhandled save error would fail the test

      expect(search.selectedRouteId, 'NLK-PMB');
      expect(shownTrips(search).first.routeId, 'NLK-PMB');
    });

    test('a saved date that is no longer on sale falls back to today', () {
      final search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(
          TripSelection(routeId: 'NLK-PMB', date: DateTime.utc(2026, 12, 20)),
        ),
      );

      expect(search.selection, TripSelection(routeId: 'NLK-PMB', date: today));
    });
  });

  group('shared links', () {
    late TripSearchController search;

    setUp(() async {
      search = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(),
      );
      await search.loadRoutes();
    });

    TripsLink link(String query) =>
        TripsLink.tryParse(Uri.parse('tdbshuttle://trips?$query'))!;

    test('shows the linked route and date, and back returns', () async {
      search.selectRoute('ERU-PMB');

      search.openLink(link('route=NLK-PMB&date=2026-12-27'));
      await pumpEventQueue();

      expect(
        search.selection,
        TripSelection(routeId: 'NLK-PMB', date: DateTime.utc(2026, 12, 27)),
      );
      expect(shownTrips(search).first.routeId, 'NLK-PMB');
      expect(search.notice, isNull);

      search.goBack();
      expect(search.selection, TripSelection(routeId: 'ERU-PMB', date: today));
    });

    test('a date that is not on sale shows today, with a notice', () {
      search.openLink(link('route=NLK-PMB&date=2026-12-01'));

      expect(search.selection, TripSelection(routeId: 'NLK-PMB', date: today));
      expect(search.notice, SelectionNotice.dateNotOnSale);
    });

    test('a date that does not exist shows today, with a notice', () {
      search.openLink(link('route=NLK-PMB&date=2026-02-30'));

      expect(search.selectedDate, today);
      expect(search.notice, SelectionNotice.dateNotOnSale);
    });

    test('an unknown route is not selected, with a notice', () {
      search.openLink(link('route=XYZ-PMB&date=2026-12-27'));

      expect(search.selectedRouteId, isNull);
      expect(search.selectedDate, DateTime.utc(2026, 12, 27));
      expect(search.notice, SelectionNotice.routeNotFound);
    });

    test('an unknown route linked before the routes load is cleared', () async {
      final early = TripSearchController(
        api: instantApi(),
        clock: clock,
        store: MemorySelectionStore(),
      );

      early.openLink(link('route=XYZ-PMB'));
      await early.start();

      expect(early.selectedRouteId, isNull);
      expect(early.trips, isNull);
      expect(early.notice, SelectionNotice.routeNotFound);
    });

    test('the notice goes away when the pilgrim picks something', () {
      search.openLink(link('route=NLK-PMB&date=2026-12-01'));

      search.selectRoute('ERU-PMB');

      expect(search.notice, isNull);
    });
  });
}

/// Storage that can't be written, as when the device is out of space.
class FailingSelectionStore implements SelectionStore {
  @override
  TripSelection? read() => null;

  @override
  Future<void> write(TripSelection selection) async =>
      throw Exception('disk full');
}
