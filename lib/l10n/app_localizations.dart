import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ml.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ml'),
  ];

  /// Title of the trips screen and of the app.
  ///
  /// In en, this message translates to:
  /// **'Pilgrim shuttle buses'**
  String get appTitle;

  /// Tooltip and screen-reader label of the language menu.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Button and screen title for the pilgrim's own bookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get myBookings;

  /// No description provided for @routeHeading.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get routeHeading;

  /// No description provided for @dateHeading.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateHeading;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @timesInIst.
  ///
  /// In en, this message translates to:
  /// **'All times are Indian Standard Time (IST).'**
  String get timesInIst;

  /// No description provided for @chooseRoute.
  ///
  /// In en, this message translates to:
  /// **'Choose a route to see the buses.'**
  String get chooseRoute;

  /// No description provided for @loadingRoutes.
  ///
  /// In en, this message translates to:
  /// **'Loading routes…'**
  String get loadingRoutes;

  /// No description provided for @loadingBuses.
  ///
  /// In en, this message translates to:
  /// **'Loading buses…'**
  String get loadingBuses;

  /// No description provided for @noBuses.
  ///
  /// In en, this message translates to:
  /// **'No buses on this date. Try another day.'**
  String get noBuses;

  /// Shown when a shared link names a route that doesn't exist.
  ///
  /// In en, this message translates to:
  /// **'That route is not available. Choose a route below.'**
  String get routeNotFound;

  /// Shown when a shared link names a date outside the 7 days on sale.
  ///
  /// In en, this message translates to:
  /// **'Buses for that date aren\'t on sale. Showing today\'s buses.'**
  String get dateNotOnSale;

  /// No description provided for @seats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat} other{{count} seats}}'**
  String seats(int count);

  /// No description provided for @seatsLeft.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {capacity} seats left'**
  String seatsLeft(int remaining, int capacity);

  /// A bus with no seats left.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get full;

  /// A bus that has already left.
  ///
  /// In en, this message translates to:
  /// **'Departed'**
  String get departed;

  /// Departure date and time of a bus.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time} IST'**
  String tripWhen(String date, String time);

  /// Shown and announced after a booking succeeds. seats is already formatted, e.g. '2 seats'.
  ///
  /// In en, this message translates to:
  /// **'Booked {seats}. Booking ID {id}.'**
  String bookedMessage(String seats, String id);

  /// No description provided for @bookSeatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Book seats'**
  String get bookSeatsTitle;

  /// No description provided for @pilgrimName.
  ///
  /// In en, this message translates to:
  /// **'Pilgrim name'**
  String get pilgrimName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @seatsHeading.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get seatsHeading;

  /// No description provided for @removeSeat.
  ///
  /// In en, this message translates to:
  /// **'Remove a seat'**
  String get removeSeat;

  /// No description provided for @addSeat.
  ///
  /// In en, this message translates to:
  /// **'Add a seat'**
  String get addSeat;

  /// No description provided for @upToSeats.
  ///
  /// In en, this message translates to:
  /// **'Up to {seats} on this bus.'**
  String upToSeats(String seats);

  /// No description provided for @bookButton.
  ///
  /// In en, this message translates to:
  /// **'Book {seats}'**
  String bookButton(String seats);

  /// No description provided for @sendingBooking.
  ///
  /// In en, this message translates to:
  /// **'Sending your booking. Please stay on this screen.'**
  String get sendingBooking;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter the pilgrim\'s name'**
  String get enterName;

  /// No description provided for @nameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 letters'**
  String get nameTooShort;

  /// No description provided for @enterPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number'**
  String get enterPhone;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit Indian mobile number'**
  String get invalidPhone;

  /// No description provided for @phoneUsedToBook.
  ///
  /// In en, this message translates to:
  /// **'The number you booked with'**
  String get phoneUsedToBook;

  /// No description provided for @showMyBookings.
  ///
  /// In en, this message translates to:
  /// **'Show my bookings'**
  String get showMyBookings;

  /// No description provided for @enterPhoneToSee.
  ///
  /// In en, this message translates to:
  /// **'Enter the phone number you booked with.'**
  String get enterPhoneToSee;

  /// No description provided for @loadingBookings.
  ///
  /// In en, this message translates to:
  /// **'Loading your bookings…'**
  String get loadingBookings;

  /// No description provided for @noBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings for +91 {phone}.'**
  String noBookings(String phone);

  /// No description provided for @cancelDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelDialogTitle;

  /// No description provided for @cancelDialogBody.
  ///
  /// In en, this message translates to:
  /// **'{route}, {when}, {seats}. The seats will be released for other pilgrims.'**
  String cancelDialogBody(String route, String when, String seats);

  /// No description provided for @keepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get keepBooking;

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @statusBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get statusBooked;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @seatsAndBookingId.
  ///
  /// In en, this message translates to:
  /// **'{seats} · Booking ID {id}'**
  String seatsAndBookingId(String seats, String id);

  /// No description provided for @confirmingCancellation.
  ///
  /// In en, this message translates to:
  /// **'Confirming the cancellation…'**
  String get confirmingCancellation;

  /// No description provided for @cannotCancelDeparted.
  ///
  /// In en, this message translates to:
  /// **'This bus left at {time} IST, so this booking can\'t be cancelled.'**
  String cannotCancelDeparted(String time);

  /// No description provided for @cancelUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm the cancellation, so this booking is still shown as active. Check your connection and try again.'**
  String get cancelUnconfirmed;

  /// No description provided for @cancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t cancel. {reason}'**
  String cancelFailed(String reason);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network problem. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This could not be found. Please refresh and try again.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidRequest.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get errorInvalidRequest;

  /// No description provided for @errorDeparted.
  ///
  /// In en, this message translates to:
  /// **'This bus has already left.'**
  String get errorDeparted;

  /// No description provided for @errorFull.
  ///
  /// In en, this message translates to:
  /// **'This bus is full.'**
  String get errorFull;

  /// No description provided for @errorNotEnoughSeats.
  ///
  /// In en, this message translates to:
  /// **'Only {seats, plural, =1{1 seat is} other{{seats} seats are}} left on this bus. Choose fewer seats.'**
  String errorNotEnoughSeats(int seats);

  /// No description provided for @errorAlreadyBooked.
  ///
  /// In en, this message translates to:
  /// **'Your earlier booking on this bus went through as booking {id}, for different details. Tap Book again only if you want another booking.'**
  String errorAlreadyBooked(String id);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ml'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ml':
      return AppLocalizationsMl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
