import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tdb_shuttle_mobile/state/selection_store.dart';
import 'package:tdb_shuttle_mobile/state/trip_selection.dart';

void main() {
  setUp(() {
    // Stands in for the device's storage, and outlives each store instance
    // the way the real storage outlives the app process.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('nothing is restored on first launch', () async {
    final store = await PrefsSelectionStore.open();

    expect(store.read(), isNull);
  });

  test('a saved selection is read back after the app restarts', () async {
    final selection = TripSelection(
      routeId: 'NLK-PMB',
      date: DateTime.utc(2026, 12, 27),
    );
    await (await PrefsSelectionStore.open()).write(selection);

    final reopened = await PrefsSelectionStore.open();

    expect(reopened.read(), selection);
  });

  test('a date with no route is saved too', () async {
    final selection = TripSelection(date: DateTime.utc(2026, 12, 24));
    final store = await PrefsSelectionStore.open();
    await store.write(
      TripSelection(routeId: 'NLK-PMB', date: DateTime.utc(2026, 12, 23)),
    );
    await store.write(selection);

    expect((await PrefsSelectionStore.open()).read(), selection);
  });

  test('storage that cannot be read falls back to memory', () async {
    final store = await openSelectionStore(
      open: () async => throw Exception('preferences unavailable'),
    );

    expect(store, isA<MemorySelectionStore>());
    expect(store.read(), isNull);
  });
}
