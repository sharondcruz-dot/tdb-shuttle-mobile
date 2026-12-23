import 'package:flutter/material.dart';

import 'api/mock_shuttle_api.dart';
import 'app.dart';
import 'state/selection_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the saved route and date before the first frame, so a reopened app
  // shows them at once instead of flashing the empty screen.
  final selectionStore = await PrefsSelectionStore.open();
  runApp(ShuttleApp(api: MockShuttleApi(), selectionStore: selectionStore));
}
