import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/reminder/reminder_service.dart';
import 'features/settings/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fontlar assets/google_fonts içinde; internetten indirilmez.
  GoogleFonts.config.allowRuntimeFetching = false;
  _registerFontLicenses();

  // Telefonda dikey kilitli; tablet (kısa kenarı 600dp ve üstü) yataya da
  // döner, oyun ekranı yatayda tahtayı solda, tuşları sağda gösterir.
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final shortestSide = view.physicalSize.shortestSide / view.devicePixelRatio;
  if (shortestSide < 600) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  final prefs = await SharedPreferences.getInstance();
  final info = await PackageInfo.fromPlatform();

  final reminder = LocalReminderService();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appVersionProvider.overrideWithValue(
        '${info.version} (${info.buildNumber})',
      ),
      reminderServiceProvider.overrideWithValue(reminder),
    ],
  );

  // Hatırlatma açıksa planı tazele; açılışı bekletmez.
  unawaited(
    container
        .read(settingsProvider.notifier)
        .syncReminder()
        .catchError((Object e) => debugPrint('Hatırlatma kurulamadı: $e')),
  );

  // Bildirime dokunulunca (uygulama kapalıyken açıldıysa da) günün bulmacası
  // açılır; isteği ana iskelet karşılar.
  void openDaily() =>
      container.read(openDailyRequestProvider.notifier).request();
  reminder.onTap = openDaily;
  unawaited(
    reminder
        .launchedFromNotification()
        .then((launched) => launched ? openDaily() : null)
        .catchError((Object e) => debugPrint('Bildirim bilgisi alınamadı: $e')),
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const SudokuApp()),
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
