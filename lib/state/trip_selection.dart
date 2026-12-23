import '../util/ist.dart';

/// What the pilgrim is looking at: a route (or none yet) and a date.
///
/// This is what is saved between launches, carried by a shared link and
/// remembered for the system back button.
class TripSelection {
  const TripSelection({this.routeId, required this.date});

  final String? routeId;

  /// IST calendar date, as a UTC midnight value (see `util/ist.dart`).
  final DateTime date;

  TripSelection withRoute(String? routeId) =>
      TripSelection(routeId: routeId, date: date);

  TripSelection withDate(DateTime date) =>
      TripSelection(routeId: routeId, date: date);

  @override
  bool operator ==(Object other) =>
      other is TripSelection &&
      other.routeId == routeId &&
      isSameDay(other.date, date);

  @override
  int get hashCode => Object.hash(routeId, date.year, date.month, date.day);

  @override
  String toString() => 'TripSelection($routeId, ${formatIsoDate(date)})';
}
