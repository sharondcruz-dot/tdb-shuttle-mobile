import 'package:flutter/services.dart';

/// The 10-digit national mobile number inside [input].
///
/// Pasted and autofilled numbers often carry the +91 country code or a 0
/// trunk prefix. They are removed before anything else, so
/// `+91 98765 43210` becomes `9876543210` instead of being cut to the wrong
/// 10 digits (`9198765432`).
String nationalMobileDigits(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length > 10 && digits.startsWith('91')) return digits.substring(2);
  if (digits.length > 10 && digits.startsWith('0')) return digits.substring(1);
  return digits;
}

/// Keeps the phone field to at most 10 national digits.
///
/// Input that is still longer than 10 digits after removing the prefix is
/// rejected (the field keeps its old value) rather than silently truncated.
class IndianMobileInputFormatter extends TextInputFormatter {
  const IndianMobileInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = nationalMobileDigits(newValue.text);
    if (digits.length > 10) return oldValue;
    if (digits == newValue.text) return newValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
