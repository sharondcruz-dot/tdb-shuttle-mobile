import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_exception.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../state/load.dart';
import '../state/my_bookings_controller.dart';
import '../util/clock.dart';
import '../util/phone_input_formatter.dart';
import '../util/validators.dart';
import 'status_views.dart';
import 'wrapping_app_bar.dart';

/// A pilgrim enters their phone number and sees, and can cancel, their
/// bookings.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final MyBookingsController _controller;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    _controller = context.read<MyBookingsController>();
    // Whoever opens this screen starts the lookup (see TripsScreen); doing
    // it here would notify listeners in the middle of a build.
    _phone = TextEditingController(text: _controller.phone);
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _search() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _controller.load(_phone.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MyBookingsController>();
    final now = context.read<Clock>().now();
    final l10n = context.l10n;
    return Scaffold(
      appBar: wrappingAppBar(context, title: l10n.myBookings),
      body: RefreshIndicator(
        onRefresh: controller.reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _phone,
                decoration: InputDecoration(
                  label: Text(
                    l10n.phoneNumber,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                  // Labels wrap rather than being cut off at large font
                  // sizes; the longer explanation goes in the helper.
                  helper: Text(l10n.phoneUsedToBook),
                  prefixText: '+91 ',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.search,
                inputFormatters: const [IndianMobileInputFormatter()],
                autofillHints: const [AutofillHints.telephoneNumberNational],
                validator: (value) => validatePhone(value, l10n),
                onFieldSubmitted: (_) => _search(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _search, child: Text(l10n.showMyBookings)),
            const SizedBox(height: 8),
            Text(l10n.timesInIst),
            const SizedBox(height: 8),
            ..._results(l10n, controller, now),
          ],
        ),
      ),
    );
  }

  List<Widget> _results(
    AppLocalizations l10n,
    MyBookingsController controller,
    DateTime now,
  ) {
    return switch (controller.bookings) {
      null => [
        MessageView(
          icon: Icons.confirmation_number_outlined,
          message: l10n.enterPhoneToSee,
        ),
      ],
      Loading() => [LoadingView(message: l10n.loadingBookings)],
      LoadFailed(:final error) => [
        MessageView.error(error: error, onRetry: controller.reload),
      ],
      Loaded(value: final list) when list.isEmpty => [
        MessageView(
          icon: Icons.event_busy,
          message: l10n.noBookings(controller.phone ?? ''),
        ),
      ],
      Loaded(value: final list) => [
        for (final booking in list)
          BookingCard(
            key: ValueKey(booking.id),
            booking: booking,
            now: now,
            cancelling: controller.isCancelling(booking.id),
            canCancel: controller.canCancel(booking),
            error: controller.cancelError(booking.id),
            onCancel: () => _confirmAndCancel(booking),
          ),
      ],
    };
  }

  Future<void> _confirmAndCancel(Booking booking) async {
    final l10n = context.l10n;
    final body = l10n.cancelDialogBody(
      booking.routeName,
      context.departure(booking.departure),
      l10n.seats(booking.seats),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cancelDialogTitle),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.keepBooking),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.cancelBooking),
          ),
        ],
      ),
    );
    if (confirmed == true) await _controller.cancel(booking);
  }
}

/// One booking: where and when, seats, status, and the cancel action or the
/// reason there isn't one.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.now,
    required this.cancelling,
    required this.canCancel,
    required this.error,
    required this.onCancel,
  });

  final Booking booking;
  final DateTime now;
  final bool cancelling;
  final bool canCancel;
  final Object? error;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final cancelled = booking.status == BookingStatus.cancelled;
    final departed = booking.hasDeparted(now);
    final status = cancelled
        ? l10n.statusCancelled
        : departed
        ? l10n.departed
        : l10n.statusBooked;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wraps rather than a Row, so the status moves under the route
            // when both don't fit (large font sizes, Malayalam).
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(booking.routeName, style: theme.textTheme.titleMedium),
                Chip(label: Text(status)),
              ],
            ),
            Text(context.departure(booking.departure)),
            Text(l10n.seatsAndBookingId(l10n.seats(booking.seats), booking.id)),
            if (cancelling)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.confirmingCancellation),
              ),
            if (!cancelled && departed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.cannotCancelDeparted(context.istTime(booking.departure)),
                ),
              ),
            if (error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                // Announced by screen readers, so a failed cancel is heard.
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _cancelFailedMessage(l10n, error),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            if (canCancel)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: Text(l10n.cancelBooking),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _cancelFailedMessage(AppLocalizations l10n, Object error) =>
    error is ApiException && error.code == ApiErrorCode.network
    // The server may or may not have cancelled it; say only what we know.
    ? l10n.cancelUnconfirmed
    : l10n.cancelFailed(describeError(l10n, error));
