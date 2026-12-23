import 'package:flutter/material.dart';

import 'api/mock_shuttle_api.dart';
import 'app.dart';
import 'state/language.dart';
import 'state/selection_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the saved route, date and language before the first frame, so a
  // reopened app shows them at once instead of flashing the defaults.
  final (selectionStore, languageStore) = await (
    openSelectionStore(),
    openLanguageStore(),
  ).wait;
  runApp(
    ShuttleApp(
      api: MockShuttleApi(),
      selectionStore: selectionStore,
      languageStore: languageStore,
    ),
  );
}
