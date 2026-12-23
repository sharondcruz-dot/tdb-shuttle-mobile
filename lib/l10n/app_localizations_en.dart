// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pilgrim shuttle buses';

  @override
  String get language => 'Language';

  @override
  String get myBookings => 'My bookings';

  @override
  String get routeHeading => 'Route';

  @override
  String get dateHeading => 'Date';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get timesInIst => 'All times are Indian Standard Time (IST).';

  @override
  String get chooseRoute => 'Choose a route to see the buses.';

  @override
  String get loadingRoutes => 'Loading routes…';

  @override
  String get loadingBuses => 'Loading buses…';

  @override
  String get noBuses => 'No buses on this date. Try another day.';

  @override
  String get routeNotFound =>
      'That route is not available. Choose a route below.';

  @override
  String get dateNotOnSale =>
      'Buses for that date aren\'t on sale. Showing today\'s buses.';

  @override
  String seats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats',
      one: '1 seat',
    );
    return '$_temp0';
  }

  @override
  String seatsLeft(int remaining, int capacity) {
    return '$remaining of $capacity seats left';
  }

  @override
  String get full => 'Full';

  @override
  String get departed => 'Departed';

  @override
  String tripWhen(String date, String time) {
    return '$date, $time IST';
  }

  @override
  String bookedMessage(String seats, String id) {
    return 'Booked $seats. Booking ID $id.';
  }

  @override
  String get bookSeatsTitle => 'Book seats';

  @override
  String get pilgrimName => 'Pilgrim name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get seatsHeading => 'Seats';

  @override
  String get removeSeat => 'Remove a seat';

  @override
  String get addSeat => 'Add a seat';

  @override
  String upToSeats(String seats) {
    return 'Up to $seats on this bus.';
  }

  @override
  String bookButton(String seats) {
    return 'Book $seats';
  }

  @override
  String get sendingBooking =>
      'Sending your booking. Please stay on this screen.';

  @override
  String get enterName => 'Enter the pilgrim\'s name';

  @override
  String get nameTooShort => 'Name must be at least 2 letters';

  @override
  String get enterPhone => 'Enter a phone number';

  @override
  String get invalidPhone => 'Enter a 10-digit Indian mobile number';

  @override
  String get phoneUsedToBook => 'The number you booked with';

  @override
  String get showMyBookings => 'Show my bookings';

  @override
  String get enterPhoneToSee => 'Enter the phone number you booked with.';

  @override
  String get loadingBookings => 'Loading your bookings…';

  @override
  String noBookings(String phone) {
    return 'No bookings for +91 $phone.';
  }

  @override
  String get cancelDialogTitle => 'Cancel this booking?';

  @override
  String cancelDialogBody(String route, String when, String seats) {
    return '$route, $when, $seats. The seats will be released for other pilgrims.';
  }

  @override
  String get keepBooking => 'Keep booking';

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get statusBooked => 'Booked';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String seatsAndBookingId(String seats, String id) {
    return '$seats · Booking ID $id';
  }

  @override
  String get confirmingCancellation => 'Confirming the cancellation…';

  @override
  String cannotCancelDeparted(String time) {
    return 'This bus left at $time IST, so this booking can\'t be cancelled.';
  }

  @override
  String get cancelUnconfirmed =>
      'Couldn\'t confirm the cancellation, so this booking is still shown as active. Check your connection and try again.';

  @override
  String cancelFailed(String reason) {
    return 'Couldn\'t cancel. $reason';
  }

  @override
  String get retry => 'Retry';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork =>
      'Network problem. Check your connection and try again.';

  @override
  String get errorNotFound =>
      'This could not be found. Please refresh and try again.';

  @override
  String get errorInvalidRequest => 'Check the details and try again.';

  @override
  String get errorDeparted => 'This bus has already left.';

  @override
  String get errorFull => 'This bus is full.';

  @override
  String errorNotEnoughSeats(int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$seats seats are',
      one: '1 seat is',
    );
    return 'Only $_temp0 left on this bus. Choose fewer seats.';
  }

  @override
  String errorAlreadyBooked(String id) {
    return 'Your earlier booking on this bus went through as booking $id, for different details. Tap Book again only if you want another booking.';
  }
}
