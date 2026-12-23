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
  return GoRouter(
    initialLocation: TripsLink.path,
    routes: [
      GoRoute(
        path: TripsLink.path,
        builder: (context, state) => const TripsScreen(),
      ),
    ],
    redirect: (context, state) {
      final uri = state.uri;
      if (TripsLink.tryParse(uri) case final link?) search.openLink(link);
      // Anything other than the bare path, including unknown paths, lands on
      // the trips screen rather than an error page.
      return uri.toString() == TripsLink.path ? null : TripsLink.path;
    },
  );
}
