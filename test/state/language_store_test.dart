import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tdb_shuttle_mobile/state/language.dart';

class BrokenStore implements LanguageStore {
  @override
  String? read() => null;

  @override
  Future<void> write(String languageCode) async => throw Exception('disk full');
}

void main() {
  setUp(() {
    // Stands in for the device's storage, and outlives each store instance
    // the way the real storage outlives the app process.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('no language is chosen on first launch', () async {
    final controller = LanguageController(await PrefsLanguageStore.open());

    expect(controller.locale, isNull);
  });

  test('the chosen language is read back after the app restarts', () async {
    await LanguageController(
      await PrefsLanguageStore.open(),
    ).choose(const Locale('ml'));

    final reopened = LanguageController(await PrefsLanguageStore.open());

    expect(reopened.locale, const Locale('ml'));
  });

  test('an unknown saved language is ignored', () {
    final controller = LanguageController(MemoryLanguageStore('fr'));

    expect(controller.locale, isNull);
  });

  test('the choice still applies when it cannot be saved', () async {
    final controller = LanguageController(BrokenStore());

    await controller.choose(const Locale('ml'));

    expect(controller.locale, const Locale('ml'));
  });

  test('storage that cannot be opened falls back to memory', () async {
    final store = await openLanguageStore(
      open: () async => throw Exception('no storage'),
    );

    expect(store, isA<MemoryLanguageStore>());
  });
}
