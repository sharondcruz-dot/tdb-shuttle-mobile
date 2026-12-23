import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api/shuttle_api.dart';
import 'state/trip_search_controller.dart';
import 'ui/trips_screen.dart';
import 'util/clock.dart';

class ShuttleApp extends StatelessWidget {
  const ShuttleApp({super.key, required this.api, this.clock = const Clock()});

  final ShuttleApi api;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ShuttleApi>.value(value: api),
        Provider<Clock>.value(value: clock),
        ChangeNotifierProvider(
          create: (_) =>
              TripSearchController(api: api, clock: clock)..loadRoutes(),
        ),
      ],
      child: MaterialApp(
        title: 'TDB Shuttle',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.deepOrange),
        home: const TripsScreen(),
      ),
    );
  }
}
