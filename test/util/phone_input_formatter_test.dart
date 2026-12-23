import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/util/phone_input_formatter.dart';

String paste(String text, {String into = ''}) =>
    const IndianMobileInputFormatter()
        .formatEditUpdate(
          TextEditingValue(text: into),
          TextEditingValue(text: text),
        )
        .text;

void main() {
  test('a pasted number with +91 keeps the real 10 digits', () {
    expect(paste('+91 98765 43210'), '9876543210');
    expect(paste('919876543210'), '9876543210');
  });

  test('a leading 0 trunk prefix is removed', () {
    expect(paste('09876543210'), '9876543210');
  });

  test('spaces, dashes and other symbols are removed', () {
    expect(paste('98765-43210'), '9876543210');
  });

  test('a number still too long is rejected, not truncated', () {
    expect(paste('12345678901', into: '98765'), '98765');
  });

  test('normal typing is unchanged', () {
    expect(paste('98765'), '98765');
  });
}
