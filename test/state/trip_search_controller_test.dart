import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/api/models.dart';
import 'package:tdb_shuttle_mobile/state/load.dart';
import 'package:tdb_shuttle_mobile/state/trip_search_controller.dart';
import 'package:tdb_shuttle_mobile/util/clock.dart';
import 'package:tdb_shuttle_mobile/util/ist.dart';

// 23 Dec 2026, 09:00 IST.
final clock = Clock(() => DateTime.utc(2026, 12, 23, 3, 30));

int seatsLeftAt(TripSearchController search, String time) {
  final trips = (search.trips! as Loaded<List<Trip>>).value;
  return trips
      .firstWhere((t) => formatIstTime(t.departure) == time)
      .remainingSeats;
}

void main() {
  late MockShuttleApi api;
  late TripSearchController search;

  setUp(() async {
    api = MockShuttleApi(
      failureRate: 0,
      minDelay: Duration.zero,
      maxDelay: Duration.zero,
      clock: clock,
    );
    search = TripSearchController(api: api, clock: clock);
    await search.loadRoutes();
    search.selectRoute('NLK-PMB');
    await search.loadTrips();
  });

  test('a quiet refresh shows seats sold elsewhere, e.g. at the counter',
      () async {
    expect(seatsLeftAt(search, '12:00 PM'), 3);
    final trips = await api.getTrips('NLK-PMB', search.selectedDate);
    final noon = trips.firstWhere((t) => formatIstTime(t.departure) == '12:00 PM');
    await api.createBooking(BookingRequest(
        tripId: noon.id, name: 'Counter sale', phone: '9000000000', seats: 2));

    await search.refreshTripsQuietly();

    expect(seatsLeftAt(search, '12:00 PM'), 1);
  });

  test('a failed quiet refresh keeps the current list on screen', () async {
    api.failureRate = 1;

    await search.refreshTripsQuietly();

    expect(search.trips, isA<Loaded<List<Trip>>>());
    expect(seatsLeftAt(search, '12:00 PM'), 3);
  });
}
