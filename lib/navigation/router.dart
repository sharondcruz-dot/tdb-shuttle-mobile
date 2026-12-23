import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../state/trip_search_controller.dart';
import '../ui/trips_screen.dart';
import 'trips_link.dart';

/// The app's routes. There is one page, the trips screen; the booking form
/// is pushed on top of it and returns its result to it.
///
/// Every incoming location, whether a cold-start deep link, a link opened
/// while the app is running, or a mistyped one, goes through [redirect]. A
/// trips link is handed to [search] and the location is then reduced to the
/// plain [TripsLink.path]. The link is applied once, and opening the same
/// link again later is still a new navigation that gets applied.
GoRouter createRouter(TripSearchController search) {
  final navigatorKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: TripsLink.path,
    routes: [
      GoRoute(
        path: TripsLink.path,
        builder: (context, state) => const TripsScreen(),
      ),
    ],
    redirect: (context, state) {
      final uri = state.uri;
      if (TripsLink.tryParse(uri) case final link? when !link.isEmpty) {
        search.openLink(link);
        _showTrips(navigatorKey.currentState);
      }
      // Anything other than the bare path, including unknown paths, lands on
      // the trips screen rather than an error page.
      return uri.toString() == TripsLink.path ? null : TripsLink.path;
    },
  );
}

/// Closes the booking form so the pilgrim sees the route and date the link
/// asked for, instead of the selection changing unseen behind the form.
///
/// A form that is sending a booking refuses to close (its `PopScope`), and
/// is left open: closing it would lose the booking's result even though the
/// server may have taken the seats.
void _showTrips(NavigatorState? navigator) {
  navigator?.popUntil(
    (route) =>
        route.isFirst || route.popDisposition == RoutePopDisposition.doNotPop,
  );
}
