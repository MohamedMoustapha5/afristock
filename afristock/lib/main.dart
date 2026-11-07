import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/langue.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final langue = await chargerLangueInitiale(
    PreferencesLangueLocales(),
    WidgetsBinding.instance.platformDispatcher.locale,
  );

  runApp(ProviderScope(
    overrides: [langueInitialeProvider.overrideWithValue(langue)],
    child: const AfriStockApp(),
  ));
}
