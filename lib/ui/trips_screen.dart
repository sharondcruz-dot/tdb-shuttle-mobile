import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/semantics.dart' show FocusSemanticEvent;
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/language.dart';
import '../state/load.dart';
import '../state/my_bookings_controller.dart';
import '../state/trip_search_controller.dart';
import '../util/clock.dart';
import '../util/ist.dart';
import 'booking_form_screen.dart';
import 'my_bookings_screen.dart';
import 'status_views.dart';
import 'wrapping_app_bar.dart';

/// Pick a route and a date, then see that day's buses.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  /// How long after the booking form has closed a screen reader is left to
  /// announce the trip list, before its focus moves to the booked bus.
  /// TalkBack waits about half a second before announcing a new screen.
  static const screenReaderSettleTime = Duration(seconds: 1);

  /// How long after the screen reader's focus moves to the booked bus the
  /// result is shown, so it is read after the bus instead of being cut off
  /// by it.
  static const resultAfterFocusTime = Duration(milliseconds: 500);

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  /// One per trip row, so focus can be put back on the bus just booked.
  final _tripFocus = <String, FocusNode>{};

  FocusNode _focusFor(String tripId) =>
      _tripFocus.putIfAbsent(tripId, () => FocusNode(debugLabel: tripId));

  @override
  void dispose() {
    _screenReaderSettle?.cancel();
    for (final node in _tripFocus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<TripSearchController>();
    final l10n = context.l10n;
    // While there is an earlier route or date to go back to, the system back
    // button returns to it instead of leaving the app.
    return PopScope(
      canPop: !search.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) search.goBack();
      },
      child: Scaffold(
        appBar: wrappingAppBar(
          context,
          title: l10n.appTitle,
          actions: [
            const _LanguageMenu(),
            IconButton(
              tooltip: l10n.myBookings,
              icon: const Icon(Icons.confirmation_number_outlined),
              onPressed: () => _openMyBookings(context, search),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: search.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (search.notice case final notice?) _NoticeBanner(notice),
              _SectionTitle(l10n.routeHeading),
              _RoutePicker(search: search),
              _SectionTitle(l10n.dateHeading),
              _DatePicker(search: search),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(l10n.timesInIst),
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
    final l10n = context.l10n;
    if (search.selectedRouteId == null || trips == null) {
      return [
        MessageView(
          icon: Icons.directions_bus_outlined,
          message: l10n.chooseRoute,
        ),
      ];
    }
    final now = context.read<Clock>().now();
    return switch (trips) {
      Loading() => [LoadingView(message: l10n.loadingBuses)],
      LoadFailed(:final error) => [
          MessageView.error(error: error, onRetry: search.loadTrips),
        ],
      Loaded(value: final list) when list.isEmpty => [
          MessageView(
            icon: Icons.event_busy,
            message: l10n.noBuses,
          ),
        ],
      Loaded(value: final list) => [
          for (final trip in list)
            TripTile(
              trip: trip,
              now: now,
              focusNode: _focusFor(trip.id),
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
    final l10n = context.l10n;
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
    if (!mounted) return;
    search.applyBooking(booking);
    // An earlier booking's message may still be up: with a screen reader
    // on, a snackbar with an action stays until it is dismissed, and a new
    // one would wait behind it.
    messenger.removeCurrentSnackBar();
    _focusBookedTrip(
      booking.tripId,
      thenShowResult: () => messenger.showSnackBar(SnackBar(
        content:
            Text(l10n.bookedMessage(l10n.seats(booking.seats), booking.id)),
        action: SnackBarAction(
          label: l10n.myBookings,
          onPressed: () =>
              _openMyBookings(context, search, phone: booking.phone),
        ),
      )),
    );
  }

  Timer? _screenReaderSettle;

  /// Puts focus on the bus just booked, which now shows the seats left,
  /// rather than leaving it at the top of the screen, then shows the
  /// result (the snackbar, a live region, is read out as it appears).
  void _focusBookedTrip(
    String tripId, {
    required VoidCallback thenShowResult,
  }) {
    // Keyboard focus.
    final node = _focusFor(tripId)..requestFocus();
    if (!MediaQuery.accessibleNavigationOf(context)) {
      thenShowResult();
      return;
    }
    // Screen reader focus is separate and moves only on request. Moving it
    // makes TalkBack stop what it is saying and read the new item, and as
    // the booking form closes TalkBack moves its own focus onto the trip
    // list. So, one at a time: let the form close and TalkBack settle, then
    // move its focus to the bus, then show the result, which TalkBack
    // queues after the bus.
    void moveFocusThenShowResult() {
      _screenReaderSettle?.cancel();
      _screenReaderSettle = Timer(TripsScreen.screenReaderSettleTime, () {
        if (!mounted) return thenShowResult();
        node.context
            ?.findRenderObject()
            ?.sendSemanticsEvent(const FocusSemanticEvent());
        _screenReaderSettle =
            Timer(TripsScreen.resultAfterFocusTime, thenShowResult);
      });
    }

    final closing = ModalRoute.of(context)?.secondaryAnimation;
    if (closing == null || closing.isDismissed) {
      moveFocusThenShowResult();
      return;
    }
    void onStatus(AnimationStatus status) {
      if (!status.isDismissed) return;
      closing.removeStatusListener(onStatus);
      moveFocusThenShowResult();
    }

    closing.addStatusListener(onStatus);
  }

  /// Opens My bookings, looking up [phone] if given or else the number
  /// looked up last, so the pilgrim sees what the server holds now. Seats
  /// released by cancelling show up in the trip list on the way back.
  Future<void> _openMyBookings(
    BuildContext context,
    TripSearchController search, {
    String? phone,
  }) async {
    final myBookings = context.read<MyBookingsController>();
    unawaited(phone == null ? myBookings.reload() : myBookings.load(phone));
    // The booking snackbar would otherwise follow onto My bookings, where
    // its action would open the screen a second time.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
    );
    unawaited(search.refreshTripsQuietly());
  }
}

/// English / Malayalam. Each language is named in itself, so a pilgrim who
/// can't read the current one still finds their own.
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu();

  static const _languages = [('en', 'English'), ('ml', 'മലയാളം')];

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    return PopupMenuButton<String>(
      tooltip: context.l10n.language,
      icon: const Icon(Icons.translate),
      onSelected: (code) =>
          context.read<LanguageController>().choose(Locale(code)),
      itemBuilder: (context) => [
        for (final (code, name) in _languages)
          CheckedPopupMenuItem(
            value: code,
            checked: code == current,
            // Read out by the screen reader in that language's voice.
            child: Text(name, locale: Locale(code)),
          ),
      ],
    );
  }
}

/// Explains why the screen isn't showing exactly what a link asked for.
class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner(this.notice);

  final SelectionNotice notice;

  @override
  Widget build(BuildContext context) {
    final message = switch (notice) {
      SelectionNotice.routeNotFound => context.l10n.routeNotFound,
      SelectionNotice.dateNotOnSale => context.l10n.dateNotOnSale,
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
      Loading() => LoadingView(message: context.l10n.loadingRoutes),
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

/// A row of the 7 days on sale, wider than most phones.
///
/// The selected date can change without a tap on this row (a link, the back
/// button, a restored selection), so whenever it changes the row scrolls
/// just enough to show it.
class _DatePicker extends StatefulWidget {
  const _DatePicker({required this.search});

  final TripSearchController search;

  @override
  State<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<_DatePicker> {
  final _scroll = ScrollController();
  final _selectedChip = GlobalKey();
  DateTime? _revealedDate;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.search;
    final selected = search.selectedDate;
    if (_revealedDate == null || !isSameDay(_revealedDate!, selected)) {
      _revealedDate = selected;
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (i, date) in search.availableDates.indexed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: isSameDay(date, selected) ? _selectedChip : null,
                label: Text(
                  switch (i) {
                    0 => context.l10n.today,
                    1 => context.l10n.tomorrow,
                    _ => context.day(date),
                  },
                  // Read out in full: "Friday 25 December", not "Fri 25 Dec".
                  semanticsLabel: switch (i) {
                    0 => '${context.l10n.today}, ${context.fullDay(date)}',
                    1 => '${context.l10n.tomorrow}, ${context.fullDay(date)}',
                    _ => context.fullDay(date),
                  },
                ),
                selected: isSameDay(date, selected),
                onSelected: (_) => search.selectDate(date),
              ),
            ),
        ],
      ),
    );
  }

  /// Scrolls this row only. `Scrollable.ensureVisible` would also scroll the
  /// page itself to bring the row on screen, which would be jarring.
  void _revealSelected() {
    final chip = _selectedChip.currentContext?.findRenderObject();
    if (!mounted || chip == null || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.of(chip);
    // Offsets that put the chip at the row's leading and trailing edge; it
    // is fully visible anywhere between the two.
    final atStart = viewport.getOffsetToReveal(chip, 0).offset;
    final atEnd = viewport.getOffsetToReveal(chip, 1).offset;
    final position = _scroll.position;
    final target = position.pixels.clamp(atEnd, atStart).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
    if (target != position.pixels) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }
}

class TripTile extends StatelessWidget {
  const TripTile({
    super.key,
    required this.trip,
    required this.now,
    this.focusNode,
    this.onTap,
  });

  final Trip trip;
  final DateTime now;
  final FocusNode? focusNode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bookable = trip.isBookable(now);
    final l10n = context.l10n;
    final status = trip.hasDeparted(now)
        ? l10n.departed
        : trip.isFull
            ? l10n.full
            : l10n.seatsLeft(trip.remainingSeats, trip.capacity);
    final time = context.istTime(trip.departure);
    return ListTile(
      focusNode: focusNode,
      leading: const Icon(Icons.directions_bus),
      // Read out as "10:00 AM IST, 10 of 40 seats left, button".
      title: Text(time, semanticsLabel: '$time IST'),
      subtitle: Text(status),
      trailing: bookable ? const Icon(Icons.chevron_right) : null,
      enabled: bookable,
      onTap: bookable ? onTap : null,
    );
  }
}
