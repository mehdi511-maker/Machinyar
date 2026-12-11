import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/machinyar_app.dart';
import 'data/app_database.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(AppDatabase())],
      child: const MachinyarApp(),
    ),
  );
}
