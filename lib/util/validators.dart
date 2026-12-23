import '../l10n/app_localizations.dart';

/// Most seats one pilgrim can book in a single booking.
const int maxSeatsPerBooking = 10;

const int maxNameLength = 60;

/// A 10-digit Indian mobile number, which starts with 6, 7, 8 or 9.
final RegExp _indianMobile = RegExp(r'^[6-9]\d{9}$');

bool isValidName(String name) => name.trim().length >= 2;

bool isValidPhone(String phone) => _indianMobile.hasMatch(phone.trim());

String? validateName(String? value, AppLocalizations l10n) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return l10n.enterName;
  if (!isValidName(name)) return l10n.nameTooShort;
  return null;
}

String? validatePhone(String? value, AppLocalizations l10n) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return l10n.enterPhone;
  if (!isValidPhone(phone)) return l10n.invalidPhone;
  return null;
}
