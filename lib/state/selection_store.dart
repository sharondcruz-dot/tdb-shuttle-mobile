import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/ist.dart';
import 'trip_selection.dart';

/// Keeps the pilgrim's last route and date across app launches.
abstract interface class SelectionStore {
  /// The saved selection, or null if nothing (valid) was saved.
  TripSelection? read();

  Future<void> write(TripSelection selection);
}

/// [SelectionStore] backed by the platform's key-value storage
/// (SharedPreferences on Android, NSUserDefaults on iOS).
class PrefsSelectionStore implements SelectionStore {
  PrefsSelectionStore._(this._prefs);

  static const String _routeKey = 'selection.routeId';
  static const String _dateKey = 'selection.date';

  /// Loads the saved values once, so [read] can be synchronous and the first
  /// frame already shows the restored route and date.
  static Future<PrefsSelectionStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_routeKey, _dateKey},
      ),
    );
    return PrefsSelectionStore._(prefs);
  }

  final SharedPreferencesWithCache _prefs;

  @override
  TripSelection? read() {
    final date = parseIsoDate(_prefs.getString(_dateKey));
    if (date == null) return null;
    return TripSelection(routeId: _prefs.getString(_routeKey), date: date);
  }

  @override
  Future<void> write(TripSelection selection) async {
    final routeId = selection.routeId;
    await Future.wait([
      _prefs.setString(_dateKey, formatIsoDate(selection.date)),
      routeId == null
          ? _prefs.remove(_routeKey)
          : _prefs.setString(_routeKey, routeId),
    ]);
  }
}

/// Opens the device storage, or a [MemorySelectionStore] if it can't be read,
/// so a storage problem costs the restored selection rather than stopping the
/// app at the splash screen.
Future<SelectionStore> openSelectionStore({
  Future<SelectionStore> Function() open = PrefsSelectionStore.open,
}) async {
  try {
    return await open();
  } on Exception catch (e) {
    debugPrint('Could not read the saved route and date: $e');
    return MemorySelectionStore();
  }
}

/// [SelectionStore] that forgets everything when the app closes. Used in
/// tests, and when the device storage can't be read.
class MemorySelectionStore implements SelectionStore {
  MemorySelectionStore([this.saved]);

  TripSelection? saved;

  @override
  TripSelection? read() => saved;

  @override
  Future<void> write(TripSelection selection) async => saved = selection;
}
