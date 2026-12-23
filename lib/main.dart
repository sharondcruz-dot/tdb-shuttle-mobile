import 'package:flutter/material.dart';

import 'api/mock_shuttle_api.dart';
import 'app.dart';

void main() {
  runApp(ShuttleApp(api: MockShuttleApi()));
}
