import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'api/shuttle_api.dart';
import 'navigation/router.dart';
import 'state/my_bookings_controller.dart';
import 'state/pending_booking_keys.dart';
import 'state/selection_store.dart';
import 'state/trip_search_controller.dart';
import 'util/clock.dart';

class ShuttleApp extends StatefulWidget {
  const ShuttleApp({
    super.key,
    required this.api,
    required this.selectionStore,
    this.clock = const Clock(),
  });

  final ShuttleApi api;
  final SelectionStore selectionStore;
  final Clock clock;

  @override
  State<ShuttleApp> createState() => _ShuttleAppState();
}

class _ShuttleAppState extends State<ShuttleApp> {
  // Created before the router, because the router hands deep links to it.
  late final TripSearchController _search = TripSearchController(
    api: widget.api,
    clock: widget.clock,
    store: widget.selectionStore,
  )..start();

  late final GoRouter _router = createRouter(_search);

  // Outlives each booking form, so leaving the form after an error and
  // coming back carries on the same booking attempt.
  final _pendingBookingKeys = PendingBookingKeys();

  // Outlives the My bookings screen, so a cancellation still sending when
  // the pilgrim leaves shows its outcome when they come back.
  late final MyBookingsController _myBookings = MyBookingsController(
    api: widget.api,
    clock: widget.clock,
    // Fetches the seat counts rather than adding the seats back here: the
    // list on screen may already include this cancellation, and the server
    // also confirms a booking that was already cancelled.
    onCancelled: (_) => unawaited(_search.refreshTripsQuietly()),
  );

  @override
  void dispose() {
    _myBookings.dispose();
    _router.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ShuttleApi>.value(value: widget.api),
        Provider<Clock>.value(value: widget.clock),
        ChangeNotifierProvider<TripSearchController>.value(value: _search),
        Provider<PendingBookingKeys>.value(value: _pendingBookingKeys),
        ChangeNotifierProvider<MyBookingsController>.value(value: _myBookings),
      ],
      child: MaterialApp.router(
        title: 'TDB Shuttle',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
        routerConfig: _router,
      ),
    );
  }
}
