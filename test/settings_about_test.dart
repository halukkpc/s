import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

void main() {
  testWidgets('Hakkında bölümü sürümü gösterir, lisans sayfası açılır', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    LicenseRegistry.addLicense(
      () => Stream.value(const LicenseEntryWithLineBreaks(['Archivo'], 'OFL')),
    );

    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          puzzleRepositoryProvider.overrideWithValue(
            GeneratedPuzzleRepository.inline(),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
          appVersionProvider.overrideWithValue('1.2.3 (45)'),
        ],
        child: const SudokuApp(),
      ),
    );
    await settle();

    await tester.tap(find.text('Ayarlar').last);
    await settle();
    // Hakkında ayrı bir menü değil: menülerin altında düz yazı.
    expect(find.text('Hakkında'), findsNothing);
    await tester.ensureVisible(find.text('Lisanslar'));
    await settle();
    expect(find.text('Sudoku · Sürüm 1.2.3 (45)'), findsOneWidget);

    await tester.tap(find.text('Lisanslar'));
    await settle();
    expect(find.text('Archivo'), findsOneWidget);
  });
}
