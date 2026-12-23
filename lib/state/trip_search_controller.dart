import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';
import '../navigation/trips_link.dart';
import '../util/clock.dart';
import '../util/ist.dart';
import 'load.dart';
import 'selection_store.dart';
import 'trip_selection.dart';

/// Something the pilgrim should know about the route or date they see,
/// usually because a shared link asked for one that isn't available.
enum SelectionNotice { routeNotFound, dateNotOnSale }

/// Holds the route and date the pilgrim picked and the trips for them.
///
/// The selection is saved on every change so it survives the app being
/// killed, and every earlier selection is kept so the system back button can
/// return to it.
class TripSearchController extends ChangeNotifier {
  TripSearchController({
    required this._api,
    required this._clock,
    required this._store,
  }) {
    final saved = _store.read();
    _selection = TripSelection(
      routeId: saved?.routeId,
      // A date saved on an earlier day may have gone off sale since.
      date: saved != null && _isOnSale(saved.date) ? saved.date : _today,
    );
  }

  final ShuttleApi _api;
  final Clock _clock;
  final SelectionStore _store;

  late TripSelection _selection;
  final List<TripSelection> _history = [];
  SelectionNotice? _notice;

  Load<List<ShuttleRoute>> _routes = const Loading();

  /// Null until a route is picked.
  Load<List<Trip>>? _trips;

  // Each trips request takes the next number. A reply is only shown if no
  // newer request was made meanwhile, so a slow reply for a route or date the
  // pilgrim has already left can never replace the current list.
  int _tripsRequest = 0;
  int _routesRequest = 0;

  Load<List<ShuttleRoute>> get routes => _routes;
  TripSelection get selection => _selection;
  String? get selectedRouteId => _selection.routeId;
  DateTime get selectedDate => _selection.date;
  Load<List<Trip>>? get trips => _trips;
  SelectionNotice? get notice => _notice;

  /// Whether the back button should return to an earlier selection rather
  /// than leave the screen.
  bool get canGoBack => _history.isNotEmpty;

  ShuttleRoute? get selectedRoute => switch (_routes) {
    Loaded(:final value) =>
      value.where((r) => r.id == selectedRouteId).firstOrNull,
    _ => null,
  };

  DateTime get _today => istDateOf(_clock.now());

  /// Today and the next 6 days, in IST: the days the buses are sold for.
  List<DateTime> get availableDates {
    final today = _today;
    return [for (var i = 0; i < 7; i++) today.add(Duration(days: i))];
  }

  bool _isOnSale(DateTime date) =>
      availableDates.any((d) => isSameDay(d, date));

  /// Loads the routes, then the trips for a restored or linked route.
  Future<void> start() => loadRoutes();

  /// Trips are only requested once the routes are known (see [loadTrips]),
  /// so this also loads the trips for the selected route when it succeeds.
  Future<void> loadRoutes() async {
    final request = ++_routesRequest;
    _routes = const Loading();
    if (selectedRouteId != null) _trips = const Loading();
    notifyListeners();
    try {
      final routes = await _api.getRoutes();
      if (request != _routesRequest) return;
      _routes = Loaded(routes);
      _dropUnknownRoute(routes);
    } on Exception catch (e) {
      if (request != _routesRequest) return;
      _routes = LoadFailed(e);
      _trips = null; // The routes error, with its Retry, says it all.
    }
    notifyListeners();
    if (_routes is Loaded) await loadTrips();
  }

  void selectRoute(String routeId) => _moveTo(_selection.withRoute(routeId));

  void selectDate(DateTime date) => _moveTo(_selection.withDate(date));

  /// Shows the route and date from a shared link.
  ///
  /// Opening a link counts as a new selection, so back returns to what the
  /// pilgrim was looking at before. A date that is not on sale (in the past,
  /// too far ahead or not a real date) falls back to today, with a notice.
  void openLink(TripsLink link) {
    if (link.isEmpty) return;
    var next = _selection;
    SelectionNotice? notice;
    if (link.routeId case final routeId?) {
      next = next.withRoute(routeId);
    }
    if (link.hasDate) {
      final date = link.date;
      if (date != null && _isOnSale(date)) {
        next = next.withDate(date);
      } else {
        next = next.withDate(_today);
        notice = SelectionNotice.dateNotOnSale;
      }
    }
    if (_routes case Loaded(
      value: final routes,
    ) when next.routeId != null && !routes.any((r) => r.id == next.routeId)) {
      next = next.withRoute(null);
      notice = SelectionNotice.routeNotFound;
    }
    _moveTo(next, notice: notice);
  }

  /// Returns to the previous selection. Returns false if there is none.
  ///
  /// An earlier selection is checked again first: its date may have gone off
  /// sale (the app was left open overnight) and its route may have turned
  /// out to be unknown once the routes loaded. A step that no longer differs
  /// from what is on screen after those checks is skipped.
  bool goBack() {
    while (_history.isNotEmpty) {
      final previous = _stillValid(_history.removeLast());
      if (previous != _selection) {
        _apply(previous);
        return true;
      }
    }
    return false;
  }

  TripSelection _stillValid(TripSelection selection) {
    var valid = selection;
    if (!_isOnSale(valid.date)) valid = valid.withDate(_today);
    if (_routes case Loaded(value: final routes)
        when valid.routeId != null &&
            !routes.any((r) => r.id == valid.routeId)) {
      valid = valid.withRoute(null);
    }
    return valid;
  }

  void _moveTo(TripSelection next, {SelectionNotice? notice}) {
    if (next == _selection) {
      if (notice != _notice) {
        _notice = notice;
        notifyListeners();
      }
      return;
    }
    _history.add(_selection);
    _apply(next, notice: notice);
  }

  void _apply(TripSelection selection, {SelectionNotice? notice}) {
    _selection = selection;
    _notice = notice;
    unawaited(_save(selection));
    if (selection.routeId == null) {
      _tripsRequest++; // Drop any reply still on its way.
      _trips = null;
      notifyListeners();
    } else {
      loadTrips();
    }
  }

  /// Saving is a convenience for the next launch: if the device storage
  /// fails, the app carries on with the selection in memory.
  Future<void> _save(TripSelection selection) async {
    try {
      await _store.write(selection);
    } on Exception catch (e) {
      debugPrint('Could not save the selected route and date: $e');
    }
  }

  /// A restored or linked route that the server doesn't know (only possible
  /// before the routes have loaded) is cleared instead of showing an error.
  void _dropUnknownRoute(List<ShuttleRoute> routes) {
    final routeId = selectedRouteId;
    if (routeId == null || routes.any((r) => r.id == routeId)) return;
    _selection = _selection.withRoute(null);
    _notice = SelectionNotice.routeNotFound;
    _tripsRequest++;
    _trips = null;
    unawaited(_save(_selection));
  }

  Future<void> loadTrips() async {
    final routeId = selectedRouteId;
    final date = selectedDate;
    if (routeId == null) return;
    final request = ++_tripsRequest;
    if (_routes is! Loaded) {
      // Wait for the routes, so a linked route the server doesn't know gets
      // the "not available" notice rather than a failed trips call with a
      // Retry that can't help. loadRoutes loads the trips when it succeeds.
      _trips = _routes is Loading ? const Loading() : null;
      notifyListeners();
      return;
    }
    _trips = const Loading();
    notifyListeners();
    try {
      final trips = await _api.getTrips(routeId, date);
      if (request != _tripsRequest) return;
      _trips = Loaded(trips);
    } on Exception catch (e) {
      if (request != _tripsRequest) return;
      _trips = LoadFailed(e);
    }
    notifyListeners();
  }

  /// Reloads the trips in the background, without a spinner. Seats may have
  /// been sold at the counters while the pilgrim was on the booking form.
  /// If the call fails, the current list stays on screen.
  Future<void> refreshTripsQuietly() async {
    final routeId = selectedRouteId;
    if (routeId == null || _trips is! Loaded) return;
    // Not a new request number: this must not cancel a real load.
    final request = _tripsRequest;
    try {
      final trips = await _api.getTrips(routeId, selectedDate);
      // Ignore the reply if the pilgrim picked something else meanwhile.
      if (request != _tripsRequest) return;
      _trips = Loaded(trips);
      notifyListeners();
    } on Exception {
      // Keep showing the current list; pull to refresh can try again.
    }
  }

  /// Pull-to-refresh: retry whatever is missing.
  Future<void> refresh() => _routes is Loaded ? loadTrips() : loadRoutes();

  /// Shows a confirmed booking's seats as taken without another request.
  void applyBooking(Booking booking) =>
      _changeSeats(booking.tripId, -booking.seats);

  /// Gives a cancelled booking's seats back in the list on screen, so the
  /// count is right even if the next refresh fails.
  void applyCancellation(Booking booking) =>
      _changeSeats(booking.tripId, booking.seats);

  void _changeSeats(String tripId, int change) {
    final current = _trips;
    if (current is! Loaded<List<Trip>>) return;
    _trips = Loaded([
      for (final trip in current.value)
        trip.id == tripId
            ? trip.copyWith(remainingSeats: trip.remainingSeats + change)
            : trip,
    ]);
    notifyListeners();
  }
}
