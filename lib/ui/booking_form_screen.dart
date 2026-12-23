import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/shuttle_api.dart';
import '../l10n/l10n.dart';
import '../state/booking_form_controller.dart';
import '../state/pending_booking_keys.dart';
import '../util/phone_input_formatter.dart';
import '../util/validators.dart';
import 'status_views.dart';
import 'wrapping_app_bar.dart';


/// Book seats on one trip. Pops with the confirmed [Booking].
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({super.key, required this.trip, required this.route});

  final Trip trip;
  final ShuttleRoute route;

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late final BookingFormController _controller;
  int _seats = 1;

  int get _maxSeats => min(widget.trip.remainingSeats, maxSeatsPerBooking);

  @override
  void initState() {
    super.initState();
    _controller = BookingFormController(
      api: context.read<ShuttleApi>(),
      keys: context.read<PendingBookingKeys>(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final booking = await _controller.submit(
      tripId: widget.trip.id,
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      seats: _seats,
    );
    if (booking != null && mounted) Navigator.of(context).pop(booking);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final l10n = context.l10n;
        final error = _controller.error;
        // Leaving while the booking is in flight would lose its result even
        // though the server may have taken the seats, so back is blocked
        // until the reply arrives (at most a few seconds).
        return PopScope(
          canPop: !_controller.isSubmitting,
          child: Scaffold(
            appBar: wrappingAppBar(context, title: l10n.bookSeatsTitle),
            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _TripSummary(trip: widget.trip, route: widget.route),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _name,
                      // Locked while sending, so what is on screen is what
                      // was sent.
                      readOnly: _controller.isSubmitting,
                      decoration: InputDecoration(
                        // Wraps rather than being cut off at large font sizes.
                        label: Text(
                          l10n.pilgrimName,
                          softWrap: true,
                          overflow: TextOverflow.visible,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: maxNameLength,
                      autofillHints: const [AutofillHints.name],
                      validator: (v) => validateName(v, l10n),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _phone,
                      readOnly: _controller.isSubmitting,
                      decoration: InputDecoration(
                        label: Text(
                          l10n.phoneNumber,
                          softWrap: true,
                          overflow: TextOverflow.visible,
                        ),
                        prefixText: '+91 ',
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [IndianMobileInputFormatter()],
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      validator: (v) => validatePhone(v, l10n),
                    ),
                    const SizedBox(height: 16),
                    _SeatStepper(
                      value: _seats,
                      max: _maxSeats,
                      enabled: !_controller.isSubmitting,
                      onChanged: (v) => setState(() => _seats = v),
                    ),
                    Text(
                      l10n.upToSeats(l10n.seats(_maxSeats)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      // A live region: screen readers read the failure out
                      // as it appears, wherever their focus is.
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          describeError(l10n, error),
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    // Disabled while a request is in flight. The controller
                    // also ignores a second submit, for taps that land in the
                    // same frame before this button is rebuilt.
                    FilledButton(
                      onPressed: _controller.isSubmitting ? null : _submit,
                      child: _controller.isSubmitting
                          ? SizedBox.square(
                              dimension: 20,
                              // The button keeps a name while it spins.
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                semanticsLabel: l10n.sendingBooking,
                              ),
                            )
                          : Text(l10n.bookButton(l10n.seats(_seats))),
                    ),
                    if (_controller.isSubmitting) ...[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.sendingBooking,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TripSummary extends StatelessWidget {
  const _TripSummary({required this.trip, required this.route});

  final Trip trip;
  final ShuttleRoute route;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(route.name, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(context.departure(trip.departure)),
            Text(context.l10n.seatsLeft(trip.remainingSeats, trip.capacity)),
          ],
        ),
      ),
    );
  }
}

/// Seat count that cannot go below 1 or above [max].
class _SeatStepper extends StatelessWidget {
  const _SeatStepper({
    required this.value,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final int max;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canRemove = enabled && value > 1;
    final canAdd = enabled && value < max;
    return Row(
      children: [
        // One adjustable control for screen readers: "Seats, 2", and swipe
        // up or down to change it. The buttons stay for those who prefer
        // them.
        Expanded(
          child: Semantics(
            label: l10n.seatsHeading,
            value: '$value',
            increasedValue: canAdd ? '${value + 1}' : null,
            decreasedValue: canRemove ? '${value - 1}' : null,
            onIncrease: canAdd ? () => onChanged(value + 1) : null,
            onDecrease: canRemove ? () => onChanged(value - 1) : null,
            child: ExcludeSemantics(
              child: Text(
                l10n.seatsHeading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: l10n.removeSeat,
          onPressed: canRemove ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          // Already read out as the value of "Seats".
          child: ExcludeSemantics(
            child: Text(
              '$value',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: l10n.addSeat,
          onPressed: canAdd ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
