import '../util/ist.dart';

/// A shared link to a route and date, for example
/// `tdbshuttle://trips?route=NLK-PMB&date=2026-12-27`.
///
/// Both parameters are optional: a link with only a date keeps the route the
/// pilgrim already picked, and the other way round.
class TripsLink {
  const TripsLink({this.routeId, this.date, this.hasDate = false});

  static const String scheme = 'tdbshuttle';
  static const String host = 'trips';
  static const String path = '/trips';

  /// Route code in upper case, as the API uses (`NLK-PMB`).
  final String? routeId;

  /// The parsed date, or null if the link had none or it was not a real date.
  final DateTime? date;

  /// Whether the link asked for a date at all, so a bad one can be reported
  /// instead of silently ignored.
  final bool hasDate;

  bool get isEmpty => routeId == null && !hasDate;

  /// Reads a trips link, or returns null if [uri] is not one.
  ///
  /// Accepts both forms the app can receive: the custom scheme as sent by the
  /// OS (`tdbshuttle://trips?...`, where `trips` is the URI host) and the
  /// in-app path (`/trips?...`).
  static TripsLink? tryParse(Uri uri) {
    final isTrips =
        (uri.scheme == scheme && uri.host == host) ||
        (uri.host.isEmpty && uri.path == path);
    if (!isTrips) return null;
    final Map<String, String> query;
    try {
      query = uri.queryParameters;
    } on FormatException {
      // Percent-escapes that aren't valid UTF-8, such as `%FF`. Opening the
      // trips screen as it is beats go_router's error page.
      return const TripsLink();
    }
    final route = query['route']?.trim().toUpperCase();
    final dateText = query['date']?.trim();
    return TripsLink(
      routeId: route == null || route.isEmpty ? null : route,
      date: parseIsoDate(dateText),
      hasDate: dateText != null && dateText.isNotEmpty,
    );
  }

  /// The link to share for [routeId] on [date].
  static Uri build({required String routeId, required DateTime date}) => Uri(
    scheme: scheme,
    host: host,
    queryParameters: {'route': routeId, 'date': formatIsoDate(date)},
  );
}
