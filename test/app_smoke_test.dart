import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

void main() {
  testWidgets('uygulama açılır ve sekmeler arasında geçilir', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Gömülü fontların yüklenmesini bekleyip kareyi tamamlar.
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
        ],
        child: const SudokuApp(),
      ),
    );
    await settle();

    expect(find.byTooltip('Önceki hafta'), findsOneWidget);
    expect(find.text('Başla'), findsOneWidget);

    await tester.tap(find.text('Arşiv'));
    await settle();
    expect(find.text('Arşiv'), findsNWidgets(2)); // menü + başlık

    await tester.tap(find.text('İstatistik'));
    await settle();
    expect(find.text('İstatistik'), findsNWidgets(2));

    await tester.tap(find.text('Ayarlar'));
    await settle();
    expect(find.text('Ayarlar'), findsNWidgets(2));
  });

  testWidgets('Yeni oyun menüsünden Zen oyunu açılır, sayaçlar gizlidir', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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
        ],
        child: const SudokuApp(),
      ),
    );
    await settle();

    await tester.tap(find.text('Yeni oyun'));
    await settle();
    await tester.tap(find.text('Zen modu'));
    await settle();
    await tester.tap(find.text('Orta').last);
    await settle();

    expect(find.text('Zen modu · Orta'), findsOneWidget);
    expect(find.textContaining('/81 dolu'), findsNothing);
    expect(find.textContaining('kaldı'), findsNothing);
    expect(find.byTooltip('Duraklat'), findsNothing);
  });
}
