import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

/// Ekranlar büyük yazı boyutunda ve küçük/geniş ekranlarda taşmamalı.
void main() {
  const cases = [
    (Size(360, 740), 1.5, 'küçük telefon, %150 yazı'),
    (Size(390, 844), 1.3, 'telefon, %130 yazı'),
    (Size(390, 844), 2.0, 'telefon, %200 yazı'),
    (Size(820, 1180), 1.0, 'tablet'),
  ];

  for (final (size, scale, name) in cases) {
    testWidgets('taşma yok: $name', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({
        'tutorial.seen': true,
        'settings.showTimer': true,
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      Future<void> settle() async {
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.runAsync(GoogleFonts.pendingFonts);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            puzzleRepositoryProvider.overrideWithValue(
              GeneratedPuzzleRepository.inline(),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            todayProvider.overrideWithValue(DateTime(2026, 12, 8)),
          ],
          child: const SudokuApp(),
        ),
      );
      await settle();

      // Hafta şeridi: gün harfleri ve iki haneli tarihler tek satırda, kutuya sığar.
      for (final name in ['S', 'Ç']) {
        expect(
          tester.getSize(find.text(name)).height,
          lessThan(32),
          reason: name,
        );
      }
      final day = tester.getRect(find.text('13'));
      expect(day.height, lessThan(32));
      expect(day.width, lessThanOrEqualTo(36));

      // Büyük yazıda Başla ekranın altında kalabilir: sayfa kaydırılır.
      await tester.ensureVisible(find.text('Başla'));
      await settle();
      await tester.tap(find.text('Başla'));
      await settle();
      await tester.tap(find.byTooltip('Geri'));
      await settle();

      // Yeni oyun sayfası ve Zen oyun.
      // Küçük ekranda büyük yazıyla düğmeler ekranın altında kalabilir;
      // ana ekran ve menü kaydırılabilir, önce oraya kaydırılır.
      await tester.ensureVisible(find.text('Yeni oyun'));
      await settle();
      await tester.tap(find.text('Yeni oyun'));
      await settle();
      await tester.ensureVisible(find.text('Kâbus'));
      await settle();
      await tester.tap(find.text('Kâbus'));
      await settle();
      // Yarım günlük bulmaca yeni oyuna engel değil: onay sorulmaz.
      expect(find.text('Yarım oyun silinsin mi?'), findsNothing);
      await tester.tap(find.byTooltip('Geri'));
      await settle();

      for (final tab in ['İstatistik', 'Ayarlar']) {
        await tester.tap(find.text(tab).last);
        await settle();
      }
      for (final page in [
        'Oyun',
        'Görünüm',
        'Hatırlatma',
        'Teknikler',
        'Veriler',
      ]) {
        // Büyük yazıda alttaki satırlar ekranın dışında kalabilir.
        await tester.ensureVisible(find.text(page));
        await settle();
        await tester.tap(find.text(page));
        await settle();
        await tester.tap(find.byTooltip('Geri'));
        await settle();
      }
      // Taşma olursa Flutter hata fırlatır ve test başarısız olur.
    });
  }
}
