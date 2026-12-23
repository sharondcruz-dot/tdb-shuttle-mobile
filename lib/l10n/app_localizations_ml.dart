// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get appTitle => 'തീർത്ഥാടക ഷട്ടിൽ ബസുകൾ';

  @override
  String get language => 'ഭാഷ';

  @override
  String get myBookings => 'എന്റെ ബുക്കിംഗുകൾ';

  @override
  String get routeHeading => 'റൂട്ട്';

  @override
  String get dateHeading => 'തീയതി';

  @override
  String get today => 'ഇന്ന്';

  @override
  String get tomorrow => 'നാളെ';

  @override
  String get timesInIst =>
      'എല്ലാ സമയങ്ങളും ഇന്ത്യൻ സ്റ്റാൻഡേർഡ് സമയത്തിൽ (IST) ആണ്.';

  @override
  String get chooseRoute => 'ബസുകൾ കാണാൻ ഒരു റൂട്ട് തിരഞ്ഞെടുക്കുക.';

  @override
  String get loadingRoutes => 'റൂട്ടുകൾ ലോഡ് ചെയ്യുന്നു…';

  @override
  String get loadingBuses => 'ബസുകൾ ലോഡ് ചെയ്യുന്നു…';

  @override
  String get noBuses => 'ഈ തീയതിയിൽ ബസുകളില്ല. മറ്റൊരു ദിവസം നോക്കുക.';

  @override
  String get routeNotFound =>
      'ആ റൂട്ട് ലഭ്യമല്ല. താഴെ നിന്ന് ഒരു റൂട്ട് തിരഞ്ഞെടുക്കുക.';

  @override
  String get dateNotOnSale =>
      'ആ തീയതിയിലെ ടിക്കറ്റുകൾ ഇപ്പോൾ ലഭ്യമല്ല. ഇന്നത്തെ ബസുകൾ കാണിക്കുന്നു.';

  @override
  String seats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count സീറ്റുകൾ',
      one: '1 സീറ്റ്',
    );
    return '$_temp0';
  }

  @override
  String seatsLeft(int remaining, int capacity) {
    return '$capacity സീറ്റുകളിൽ $remaining എണ്ണം ബാക്കി';
  }

  @override
  String get full => 'നിറഞ്ഞു';

  @override
  String get departed => 'പുറപ്പെട്ടു';

  @override
  String tripWhen(String date, String time) {
    return '$date, $time IST';
  }

  @override
  String bookedMessage(String seats, String id) {
    return '$seats ബുക്ക് ചെയ്തു. ബുക്കിംഗ് ഐഡി $id.';
  }

  @override
  String get bookSeatsTitle => 'സീറ്റ് ബുക്ക് ചെയ്യുക';

  @override
  String get pilgrimName => 'തീർത്ഥാടകന്റെ പേര്';

  @override
  String get phoneNumber => 'ഫോൺ നമ്പർ';

  @override
  String get seatsHeading => 'സീറ്റുകൾ';

  @override
  String get removeSeat => 'ഒരു സീറ്റ് കുറയ്ക്കുക';

  @override
  String get addSeat => 'ഒരു സീറ്റ് കൂട്ടുക';

  @override
  String upToSeats(String seats) {
    return 'ഈ ബസിൽ പരമാവധി $seats.';
  }

  @override
  String bookButton(String seats) {
    return '$seats ബുക്ക് ചെയ്യുക';
  }

  @override
  String get sendingBooking =>
      'നിങ്ങളുടെ ബുക്കിംഗ് അയയ്ക്കുന്നു. ദയവായി ഈ സ്ക്രീനിൽ തുടരുക.';

  @override
  String get enterName => 'തീർത്ഥാടകന്റെ പേര് നൽകുക';

  @override
  String get nameTooShort => 'പേരിൽ കുറഞ്ഞത് 2 അക്ഷരങ്ങൾ വേണം';

  @override
  String get enterPhone => 'ഫോൺ നമ്പർ നൽകുക';

  @override
  String get invalidPhone => '10 അക്കമുള്ള ഇന്ത്യൻ മൊബൈൽ നമ്പർ നൽകുക';

  @override
  String get phoneUsedToBook => 'ബുക്ക് ചെയ്യാൻ ഉപയോഗിച്ച നമ്പർ';

  @override
  String get showMyBookings => 'എന്റെ ബുക്കിംഗുകൾ കാണിക്കുക';

  @override
  String get enterPhoneToSee => 'ബുക്ക് ചെയ്യാൻ ഉപയോഗിച്ച ഫോൺ നമ്പർ നൽകുക.';

  @override
  String get loadingBookings => 'നിങ്ങളുടെ ബുക്കിംഗുകൾ ലോഡ് ചെയ്യുന്നു…';

  @override
  String noBookings(String phone) {
    return '+91 $phone എന്ന നമ്പറിൽ ബുക്കിംഗുകളൊന്നുമില്ല.';
  }

  @override
  String get cancelDialogTitle => 'ഈ ബുക്കിംഗ് റദ്ദാക്കണോ?';

  @override
  String cancelDialogBody(String route, String when, String seats) {
    return '$route, $when, $seats. ഈ സീറ്റുകൾ മറ്റ് തീർത്ഥാടകർക്ക് ലഭ്യമാകും.';
  }

  @override
  String get keepBooking => 'ബുക്കിംഗ് നിലനിർത്തുക';

  @override
  String get cancelBooking => 'ബുക്കിംഗ് റദ്ദാക്കുക';

  @override
  String get statusBooked => 'ബുക്ക് ചെയ്തു';

  @override
  String get statusCancelled => 'റദ്ദാക്കി';

  @override
  String seatsAndBookingId(String seats, String id) {
    return '$seats · ബുക്കിംഗ് ഐഡി $id';
  }

  @override
  String get confirmingCancellation => 'റദ്ദാക്കൽ സ്ഥിരീകരിക്കുന്നു…';

  @override
  String cannotCancelDeparted(String time) {
    return 'ഈ ബസ് $time IST-ന് പുറപ്പെട്ടു, അതിനാൽ ഈ ബുക്കിംഗ് റദ്ദാക്കാനാകില്ല.';
  }

  @override
  String get cancelUnconfirmed =>
      'റദ്ദാക്കൽ സ്ഥിരീകരിക്കാനായില്ല, അതിനാൽ ഈ ബുക്കിംഗ് ഇപ്പോഴും സജീവമായി കാണിക്കുന്നു. കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.';

  @override
  String cancelFailed(String reason) {
    return 'റദ്ദാക്കാനായില്ല. $reason';
  }

  @override
  String get retry => 'വീണ്ടും ശ്രമിക്കുക';

  @override
  String get errorGeneric =>
      'എന്തോ പിശക് സംഭവിച്ചു. ദയവായി വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get errorNetwork =>
      'നെറ്റ്‌വർക്ക് പ്രശ്നം. കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get errorNotFound =>
      'ഇത് കണ്ടെത്താനായില്ല. പുതുക്കി വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get errorInvalidRequest => 'വിവരങ്ങൾ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കുക.';

  @override
  String get errorDeparted => 'ഈ ബസ് ഇതിനകം പുറപ്പെട്ടു.';

  @override
  String get errorFull => 'ഈ ബസ് നിറഞ്ഞു.';

  @override
  String errorNotEnoughSeats(int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$seats സീറ്റുകൾ',
      one: '1 സീറ്റ്',
    );
    return 'ഈ ബസിൽ $_temp0 മാത്രമേ ബാക്കിയുള്ളൂ. കുറച്ച് സീറ്റുകൾ തിരഞ്ഞെടുക്കുക.';
  }

  @override
  String errorAlreadyBooked(String id) {
    return 'ഈ ബസിലെ നിങ്ങളുടെ മുൻ ബുക്കിംഗ് $id എന്ന നമ്പറിൽ, വ്യത്യസ്ത വിവരങ്ങളോടെ, പൂർത്തിയായിട്ടുണ്ട്. മറ്റൊരു ബുക്കിംഗ് വേണമെങ്കിൽ മാത്രം വീണ്ടും ബുക്ക് ചെയ്യുക.';
  }
}
