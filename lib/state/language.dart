import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The languages the app is translated into, by language code.
const Set<String> supportedLanguageCodes = {'en', 'ml'};

/// The interface language the pilgrim chose, remembered across launches.
///
/// Until they choose, [locale] is null and the app follows the device:
/// Malayalam on a Malayalam phone, English otherwise.
class LanguageController extends ChangeNotifier {
  LanguageController(this._store) : _locale = _parse(_store.read());

  final LanguageStore _store;
  Locale? _locale;

  Locale? get locale => _locale;

  Future<void> choose(Locale locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    try {
      await _store.write(locale.languageCode);
    } on Exception catch (e) {
      // The choice still applies now; it just won't survive a restart.
      debugPrint('Could not save the language: $e');
    }
  }

  static Locale? _parse(String? code) =>
      supportedLanguageCodes.contains(code) ? Locale(code!) : null;
}

/// Keeps the chosen language code across app launches.
abstract interface class LanguageStore {
  /// The saved language code, or null if none was saved.
  String? read();

  Future<void> write(String languageCode);
}

/// [LanguageStore] backed by the platform's key-value storage.
class PrefsLanguageStore implements LanguageStore {
  PrefsLanguageStore._(this._prefs);

  static const String _key = 'language';

  /// Loads the saved value once, so the first frame is already in the
  /// chosen language.
  static Future<PrefsLanguageStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {_key}),
    );
    return PrefsLanguageStore._(prefs);
  }

  final SharedPreferencesWithCache _prefs;

  @override
  String? read() => _prefs.getString(_key);

  @override
  Future<void> write(String languageCode) =>
      _prefs.setString(_key, languageCode);
}

/// Opens the device storage, or a [MemoryLanguageStore] if it can't be
/// read, so a storage problem costs the remembered language rather than
/// stopping the app at the splash screen.
Future<LanguageStore> openLanguageStore({
  Future<LanguageStore> Function() open = PrefsLanguageStore.open,
}) async {
  try {
    return await open();
  } on Exception catch (e) {
    debugPrint('Could not read the saved language: $e');
    return MemoryLanguageStore();
  }
}

/// [LanguageStore] that forgets when the app closes. Used in tests, and
/// when the device storage can't be read.
class MemoryLanguageStore implements LanguageStore {
  MemoryLanguageStore([this.saved]);

  String? saved;

  @override
  String? read() => saved;

  @override
  Future<void> write(String languageCode) async => saved = languageCode;
}
