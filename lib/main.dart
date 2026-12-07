import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/settings/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fontlar assets/google_fonts içinde; internetten indirilmez.
  GoogleFonts.config.allowRuntimeFetching = false;
  _registerFontLicenses();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const SudokuApp(),
    ),
  );
}

void _registerFontLicenses() {
  const fonts = {
    'Anton': 'anton',
    'Archivo': 'archivo',
    'Archivo Narrow': 'archivonarrow',
    'JetBrains Mono': 'jetbrainsmono',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: name, value: file) in fonts.entries) {
      final text = await rootBundle.loadString('assets/licenses/$file-OFL.txt');
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
