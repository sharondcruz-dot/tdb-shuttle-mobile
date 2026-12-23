/// Most seats one pilgrim can book in a single booking.
const int maxSeatsPerBooking = 10;

const int maxNameLength = 60;

/// A 10-digit Indian mobile number, which starts with 6, 7, 8 or 9.
final RegExp _indianMobile = RegExp(r'^[6-9]\d{9}$');

bool isValidName(String name) => name.trim().length >= 2;

bool isValidPhone(String phone) => _indianMobile.hasMatch(phone.trim());

String? validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return "Enter the pilgrim's name";
  if (!isValidName(name)) return 'Name must be at least 2 letters';
  return null;
}

String? validatePhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return 'Enter a phone number';
  if (!isValidPhone(phone)) return 'Enter a 10-digit Indian mobile number';
  return null;
}
