import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/api/api_exception.dart';
import 'package:tdb_shuttle_mobile/l10n/app_localizations.dart';
import 'package:tdb_shuttle_mobile/ui/status_views.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ml = lookupAppLocalizations(const Locale('ml'));

  ApiException error(ApiErrorCode code, {int? seatsLeft, String? bookingId}) =>
      ApiException(
        code,
        'server text',
        seatsLeft: seatsLeft,
        bookingId: bookingId,
      );

  test('every API error has its own message in both languages', () {
    for (final code in ApiErrorCode.values) {
      final e = error(code, seatsLeft: 3, bookingId: 'TDB00007');
      final english = describeError(en, e);
      final malayalam = describeError(ml, e);

      expect(english, isNot(en.errorGeneric), reason: code.name);
      expect(malayalam, isNot(english), reason: code.name);
      expect(malayalam, isNot(contains('server text')), reason: code.name);
    }
  });

  test('messages carry the seats left and the earlier booking', () {
    final seats = error(ApiErrorCode.notEnoughSeats, seatsLeft: 3);
    final booked = error(
      ApiErrorCode.idempotencyKeyReused,
      bookingId: 'TDB00007',
    );

    expect(
      describeError(en, seats),
      'Only 3 seats are left on this bus. Choose fewer seats.',
    );
    expect(describeError(ml, seats), contains('3 സീറ്റുകൾ'));
    expect(describeError(en, booked), contains('TDB00007'));
    expect(describeError(ml, booked), contains('TDB00007'));
  });

  test('anything else gets the general message', () {
    expect(describeError(ml, StateError('bug')), ml.errorGeneric);
  });
}
