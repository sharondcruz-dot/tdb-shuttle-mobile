import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';
import '../util/clock.dart';
import '../util/ist.dart';
import 'load.dart';

/// Holds the route and date the pilgrim picked and the trips for them.
class TripSearchController extends ChangeNotifier {
  TripSearchController({required this._api, required Clock clock})
      : _clock = clock,
        _selectedDate = istDateOf(clock.now());

  final ShuttleApi _api;
  final Clock _clock;

  Load<List<ShuttleRoute>> _routes = const Loading();
  String? _selectedRouteId;
  DateTime _selectedDate;

  /// Null until a route is picked.
  Load<List<Trip>>? _trips;

  Load<List<ShuttleRoute>> get routes => _routes;
  String? get selectedRouteId => _selectedRouteId;
  DateTime get selectedDate => _selectedDate;
  Load<List<Trip>>? get trips => _trips;

  ShuttleRoute? get selectedRoute => switch (_routes) {
        Loaded(:final value) =>
          value.where((r) => r.id == _selectedRouteId).firstOrNull,
        _ => null,
      };

  /// Today and the next 6 days, in IST: the days the buses are sold for.
  List<DateTime> get availableDates {
    final today = istDateOf(_clock.now());
    return [for (var i = 0; i < 7; i++) today.add(Duration(days: i))];
  }

  Future<void> loadRoutes() async {
    _routes = const Loading();
    notifyListeners();
    try {
      _routes = Loaded(await _api.getRoutes());
    } on Exception catch (e) {
      _routes = LoadFailed(e);
    }
    notifyListeners();
  }

  void selectRoute(String routeId) {
    if (routeId == _selectedRouteId) return;
    _selectedRouteId = routeId;
    loadTrips();
  }

  void selectDate(DateTime date) {
    if (isSameDay(date, _selectedDate)) return;
    _selectedDate = date;
    if (_selectedRouteId == null) {
      notifyListeners();
    } else {
      loadTrips();
    }
  }

  Future<void> loadTrips() async {
    final routeId = _selectedRouteId;
    if (routeId == null) return;
    _trips = const Loading();
    notifyListeners();
    try {
      _trips = Loaded(await _api.getTrips(routeId, _selectedDate));
    } on Exception catch (e) {
      _trips = LoadFailed(e);
    }
    notifyListeners();
  }

  /// Reloads the trips in the background, without a spinner. Seats may have
  /// been sold at the counters while the pilgrim was on the booking form.
  /// If the call fails, the current list stays on screen.
  Future<void> refreshTripsQuietly() async {
    final routeId = _selectedRouteId;
    final date = _selectedDate;
    if (routeId == null || _trips is! Loaded) return;
    try {
      final trips = await _api.getTrips(routeId, date);
      // Ignore the reply if the pilgrim picked something else meanwhile.
      if (routeId != _selectedRouteId || !isSameDay(date, _selectedDate)) {
        return;
      }
      _trips = Loaded(trips);
      notifyListeners();
    } on Exception {
      // Keep showing the current list; pull to refresh can try again.
    }
  }

  /// Pull-to-refresh: retry whatever is missing.
  Future<void> refresh() =>
      _routes is Loaded ? loadTrips() : loadRoutes();

  /// Shows a confirmed booking's seats as taken without another request.
  void applyBooking(Booking booking) {
    final current = _trips;
    if (current is! Loaded<List<Trip>>) return;
    _trips = Loaded([
      for (final trip in current.value)
        trip.id == booking.tripId
            ? trip.copyWith(remainingSeats: trip.remainingSeats - booking.seats)
            : trip,
    ]);
    notifyListeners();
  }
}
