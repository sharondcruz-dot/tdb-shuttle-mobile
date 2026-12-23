import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_exception.dart';
import '../api/models.dart';
import '../state/load.dart';
import '../state/my_bookings_controller.dart';
import '../util/clock.dart';
import '../util/ist.dart';
import '../util/phone_input_formatter.dart';
import '../util/validators.dart';
import 'booking_form_screen.dart' show seatsLabel;
import 'status_views.dart';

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
    _phone = TextEditingController(text: _controller.phone);
    // Coming back to the screen: show what the server holds now.
    if (_controller.phone != null && _controller.bookings is! Loading) {
      _controller.reload();
    }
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
    return Scaffold(
      appBar: AppBar(title: const Text('My bookings')),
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
                decoration: const InputDecoration(
                  labelText: 'Phone number used to book',
                  prefixText: '+91 ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.search,
                inputFormatters: const [IndianMobileInputFormatter()],
                autofillHints: const [AutofillHints.telephoneNumberNational],
                validator: validatePhone,
                onFieldSubmitted: (_) => _search(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _search,
              child: const Text('Show my bookings'),
            ),
            const SizedBox(height: 8),
            const Text('All times are Indian Standard Time (IST).'),
            const SizedBox(height: 8),
            ..._results(controller, now),
          ],
        ),
      ),
    );
  }

  List<Widget> _results(MyBookingsController controller, DateTime now) {
    return switch (controller.bookings) {
      null => const [
        MessageView(
          icon: Icons.confirmation_number_outlined,
          message: 'Enter the phone number you booked with.',
        ),
      ],
      Loading() => const [LoadingView(message: 'Loading your bookings…')],
      LoadFailed(:final error) => [
        MessageView.error(error: error, onRetry: controller.reload),
      ],
      Loaded(value: final list) when list.isEmpty => [
        MessageView(
          icon: Icons.event_busy,
          message: 'No bookings for +91 ${controller.phone}.',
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(
          '${booking.routeName}, ${_when(booking)}, '
          '${seatsLabel(booking.seats)}. The seats will be released for '
          'other pilgrims.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _controller.cancel(booking);
  }
}

String _when(Booking booking) =>
    '${formatDay(istDateOf(booking.departure))}, '
    '${formatIstTime(booking.departure)} IST';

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
    final cancelled = booking.status == BookingStatus.cancelled;
    final departed = booking.hasDeparted(now);
    final status = cancelled
        ? 'Cancelled'
        : departed
        ? 'Departed'
        : 'Booked';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.routeName,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(status)),
              ],
            ),
            Text(_when(booking)),
            Text('${seatsLabel(booking.seats)} · Booking ID ${booking.id}'),
            if (cancelling)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Confirming the cancellation…'),
              ),
            if (!cancelled && departed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'This bus left at ${formatIstTime(booking.departure)} IST, '
                  "so this booking can't be cancelled.",
                ),
              ),
            if (error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                // Announced by screen readers, so a failed cancel is heard.
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _cancelFailedMessage(error),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            if (canCancel)
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel booking'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _cancelFailedMessage(Object error) =>
    error is ApiException && error.code == ApiErrorCode.network
    // The server may or may not have cancelled it; say only what we know.
    ? "Couldn't confirm the cancellation, so this booking is still shown as "
          'active. Check your connection and try again.'
    : "Couldn't cancel. ${describeError(error)}";
