import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/load.dart';
import '../state/trip_search_controller.dart';
import '../util/clock.dart';
import '../util/ist.dart';
import 'booking_form_screen.dart';
import 'status_views.dart';

/// Pick a route and a date, then see that day's buses.
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final search = context.watch<TripSearchController>();
    // While there is an earlier route or date to go back to, the system back
    // button returns to it instead of leaving the app.
    return PopScope(
      canPop: !search.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) search.goBack();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Pilgrim shuttle buses')),
        body: RefreshIndicator(
          onRefresh: search.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (search.notice case final notice?) _NoticeBanner(notice),
              const _SectionTitle('Route'),
              _RoutePicker(search: search),
              const _SectionTitle('Date'),
              _DatePicker(search: search),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text('All times are Indian Standard Time (IST).'),
              ),
              const Divider(height: 24),
              ..._tripSection(context, search),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _tripSection(BuildContext context, TripSearchController search) {
    final trips = search.trips;
    if (search.selectedRouteId == null || trips == null) {
      return const [
        MessageView(
          icon: Icons.directions_bus_outlined,
          message: 'Choose a route to see the buses.',
        ),
      ];
    }
    final now = context.read<Clock>().now();
    return switch (trips) {
      Loading() => const [LoadingView(message: 'Loading buses…')],
      LoadFailed(:final error) => [
          MessageView.error(error: error, onRetry: search.loadTrips),
        ],
      Loaded(value: final list) when list.isEmpty => const [
          MessageView(
            icon: Icons.event_busy,
            message: 'No buses on this date. Try another day.',
          ),
        ],
      Loaded(value: final list) => [
          for (final trip in list)
            TripTile(
              trip: trip,
              now: now,
              onTap: () => _openBooking(context, search, trip),
            ),
        ],
    };
  }

  Future<void> _openBooking(
    BuildContext context,
    TripSearchController search,
    Trip trip,
  ) async {
    final route = search.selectedRoute;
    if (route == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final booking = await Navigator.of(context).push<Booking>(
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(trip: trip, route: route),
      ),
    );
    if (booking == null) {
      // No booking: the attempt may have failed because seats changed.
      unawaited(search.refreshTripsQuietly());
      return;
    }
    search.applyBooking(booking);
    messenger.showSnackBar(SnackBar(
      content: Text('Booked ${seatsLabel(booking.seats)}. '
          'Booking ID ${booking.id}.'),
    ));
  }
}

/// Explains why the screen isn't showing exactly what a link asked for.
class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner(this.notice);

  final SelectionNotice notice;

  @override
  Widget build(BuildContext context) {
    final message = switch (notice) {
      SelectionNotice.routeNotFound =>
        'That route is not available. Choose a route below.',
      SelectionNotice.dateNotOnSale =>
        "Buses for that date aren't on sale. Showing today's buses.",
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      // Announced by screen readers, which otherwise wouldn't notice it.
      child: Semantics(
        liveRegion: true,
        child: Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(message),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

class _RoutePicker extends StatelessWidget {
  const _RoutePicker({required this.search});

  final TripSearchController search;

  @override
  Widget build(BuildContext context) {
    return switch (search.routes) {
      Loading() => const LoadingView(message: 'Loading routes…'),
      LoadFailed(:final error) =>
        MessageView.error(error: error, onRetry: search.loadRoutes),
      Loaded(value: final routes) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final route in routes)
                ChoiceChip(
                  label: Text(route.name),
                  selected: route.id == search.selectedRouteId,
                  onSelected: (_) => search.selectRoute(route.id),
                ),
            ],
          ),
        ),
    };
  }
}

class _DatePicker extends StatelessWidget {
  const _DatePicker({required this.search});

  final TripSearchController search;

  @override
  Widget build(BuildContext context) {
    final dates = search.availableDates;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (i, date) in dates.indexed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(switch (i) {
                  0 => 'Today',
                  1 => 'Tomorrow',
                  _ => formatDay(date),
                }),
                selected: isSameDay(date, search.selectedDate),
                onSelected: (_) => search.selectDate(date),
              ),
            ),
        ],
      ),
    );
  }
}

class TripTile extends StatelessWidget {
  const TripTile({super.key, required this.trip, required this.now, this.onTap});

  final Trip trip;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bookable = trip.isBookable(now);
    final status = trip.hasDeparted(now)
        ? 'Departed'
        : trip.isFull
            ? 'Full'
            : '${trip.remainingSeats} of ${trip.capacity} seats left';
    return ListTile(
      leading: const Icon(Icons.directions_bus),
      title: Text(formatIstTime(trip.departure)),
      subtitle: Text(status),
      trailing: bookable ? const Icon(Icons.chevron_right) : null,
      enabled: bookable,
      onTap: bookable ? onTap : null,
    );
  }
}
