import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../l10n/l10n.dart';

/// A pilgrim-friendly message for any error, in the app's language.
String describeError(AppLocalizations l10n, Object error) {
  if (error is! ApiException) return l10n.errorGeneric;
  return switch (error.code) {
    ApiErrorCode.network => l10n.errorNetwork,
    ApiErrorCode.notFound => l10n.errorNotFound,
    ApiErrorCode.invalidRequest => l10n.errorInvalidRequest,
    ApiErrorCode.tripDeparted => l10n.errorDeparted,
    ApiErrorCode.tripFull => l10n.errorFull,
    ApiErrorCode.notEnoughSeats => switch (error.seatsLeft) {
      final seats? => l10n.errorNotEnoughSeats(seats),
      null => l10n.errorInvalidRequest,
    },
    ApiErrorCode.idempotencyKeyReused => switch (error.bookingId) {
      final id? => l10n.errorAlreadyBooked(id),
      null => l10n.errorGeneric,
    },
  };
}

/// A centred icon and message, with an optional Retry button.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required String this.message,
    this.onRetry,
  }) : error = null;

  const MessageView.error({super.key, required Object this.error, this.onRetry})
    : icon = Icons.cloud_off,
      message = null;

  final IconData icon;
  final String? message;
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = message ?? describeError(l10n, error!);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icon, size: 40, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(message),
        ],
      ),
    );
  }
}
